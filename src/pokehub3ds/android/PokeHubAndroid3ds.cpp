// PokéHub 3DS – Android-Anbindung im Azahar-Fork (GPL-3.0)

#include "pokehub3ds/android/PokeHubAndroid3ds.h"

#include <chrono>
#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

#include <android/log.h>

#include "core/core.h"
#include "nuzlocke/core/duo_client.h"
#include "nuzlocke/core/duo_host.h"
#include "nuzlocke/core/duo_state.h"
#include "nuzlocke/core/game_data.h"
#include "nuzlocke/core/game_module.h"
#include "nuzlocke/core/game_oras.h"
#include "nuzlocke/core/games.h"
#include "nuzlocke/core/hub_views.h"
#include "nuzlocke/core/log.h"
#include "nuzlocke/core/save_block.h"
#include "nuzlocke/core/session.h"
#include "nuzlocke/third_party/nlohmann/json.hpp"
#include "pokehub3ds/pokehub3ds.h"

namespace pokehub3ds::android {

namespace {

// Originaldaten aus den Assets (geladen beim ersten Bedarf, eigener Mutex – blockiert keine Seiten-Abfragen)
std::mutex g_filesMutex;
std::map<std::string, std::string> g_dataFiles;
std::map<std::string, std::shared_ptr<const nuzlocke::GameData>> g_originals;

std::mutex g_mutex; // schützt Zwischenspeicher + g_data + g_duo
std::shared_ptr<const nuzlocke::GameData> g_data;
uint64_t g_dataRevision = 1;

// Zwischenspeicher für Seiten-JSONs (werden nur bei geänderter Revision / Spielstatus neu gebaut)
uint64_t g_jsonRevision = 0;
std::string g_jsonCode;
bool g_jsonActive = false;
std::string g_json;
std::shared_ptr<const nuzlocke::SaveContents> g_contents;
uint64_t g_liveBuild = 0;

uint64_t g_runBuild = 0;
uint64_t g_runRevision = 0;
std::string g_runJson;

uint64_t g_logRevision = 0;
std::string g_logJson;

uint64_t g_routesRun = 0;
uint64_t g_routesBuild = 0;
uint64_t g_routesBattle = 0;
uint64_t g_routesDuo = 0;
std::string g_routesJson;

// Duo-Host (eigener Mutex intern – nie unter g_mutex aufrufen)
std::shared_ptr<nuzlocke::duo::Host> g_duo;

std::shared_ptr<nuzlocke::duo::Host> duoHost()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_duo;
}

std::shared_ptr<const nuzlocke::GameData> originalData(const std::string& file, const std::string& variant = {})
{
    std::lock_guard<std::mutex> lock(g_filesMutex);
    const std::string key = file + "#" + variant;
    if (auto it = g_originals.find(key); it != g_originals.end())
        return it->second;
    std::shared_ptr<const nuzlocke::GameData>& data = g_originals[key];

    const auto text = g_dataFiles.find(file);
    if (text == g_dataFiles.end())
    {
        nuzlocke::Log::write("Spieldaten fehlen in der App (" + file + ")");
        return nullptr;
    }
    const auto start = std::chrono::steady_clock::now();
    std::string error;
    data = nuzlocke::GameData::fromJson(text->second, &error, variant);
    if (!data)
    {
        nuzlocke::Log::write("Spieldaten nicht geladen (" + file + "): " +
                             (error.empty() ? std::string("keine Daten") : error));
        return nullptr;
    }
    const long long ms =
        std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - start).count();
    nuzlocke::Log::write("Spieldaten geladen (" + file + (variant.empty() ? "" : ", " + data->gameName) + "): " +
                         std::to_string(data->speciesCount()) + " Pokémon, " + std::to_string(data->moveCount()) +
                         " Attacken (" + std::to_string(ms) + " ms)");
    return data;
}

void dataChangedLocked()
{
    g_dataRevision++;
    g_jsonRevision = g_runRevision = g_logRevision = g_routesRun = 0;
}

std::string dump(const nlohmann::json& j)
{
    return j.dump(-1, ' ', false, nlohmann::json::error_handler_t::replace);
}

void echoToLogcat(const std::string& text)
{
    __android_log_write(ANDROID_LOG_INFO, "PokeHub", text.c_str());
}

// Spielcode des aktuell laufenden 3DS-Spiels (leer, wenn nichts läuft)
std::string activeGameCode(bool* activeOut = nullptr)
{
    const bool active = Core::System::GetInstance().IsPoweredOn();
    if (activeOut)
        *activeOut = active;
    if (!active)
        return {};
    const unsigned long long id = pokehub3ds::currentTitleId();
    return id ? nuzlocke::oras::titleCode(id) : std::string();
}

// Welche Seiten PokéHub 3DS aktuell anbietet (Phase 9: Hauptfunktionen + Run + Duo; Rechner in Phase 10)
nlohmann::json featureFlags()
{
    return {
        {"team", true},    {"history", true}, {"run", true},   {"routes", true},
        {"duo", true},     {"pokedex", false}, {"types", false}, {"catch", false},
        {"damage", false},
    };
}

std::pair<std::shared_ptr<const nuzlocke::GameData>, uint64_t> shownData()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return {g_data, g_dataRevision};
}

} // namespace

void addDataFile(const std::string& name, std::string json)
{
    std::lock_guard<std::mutex> lock(g_filesMutex);
    g_dataFiles[name] = std::move(json);
}

void setup(const std::string& filesDir)
{
    nuzlocke::Log::setEcho(echoToLogcat);
    nuzlocke::Log::setFile(filesDir + "/pokehub.log");
    nuzlocke::Log::write("PokéHub 3DS gestartet (Android)");

    const std::string defaultFile = nuzlocke::orasModule().dataFile();
    std::shared_ptr<const nuzlocke::GameData> data = originalData(defaultFile, "omegaruby");

    const std::string runs = filesDir + "/runs";
    nuzlocke::Log::write("Run-Dateien: " + runs);
    nuzlocke::Session& s = pokehub3ds::session();
    s.setRunDir(runs);
    s.setDataProvider([](const nuzlocke::GameModule& game) -> std::shared_ptr<const nuzlocke::GameData> {
        const unsigned long long id = pokehub3ds::currentTitleId();
        std::string variant = id ? nuzlocke::identifyGame(nuzlocke::oras::titleCode(id)).key : std::string();
        if (variant.empty() && game.key() == "oras")
            variant = "omegaruby";
        {
            std::lock_guard<std::mutex> lock(g_mutex);
            if (g_data && g_data->game == game.key() && g_data->variant == variant)
                return g_data;
        }
        return originalData(game.dataFile(), variant);
    });

    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_duo)
        g_duo = std::make_shared<nuzlocke::duo::Host>(nuzlocke::duo::ClientConfig{
            nuzlocke::duo::HUB_SUPABASE_URL, nuzlocke::duo::HUB_SUPABASE_ANON_KEY, filesDir + "/duo.json"});
    if (data && data != g_data)
    {
        g_data = std::move(data);
        dataChangedLocked();
    }
}

uint64_t dataRevision()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_dataRevision;
}

void setDataSource(bool fromRom)
{
    // ROM-Daten aus .cxi kommen erst in Phase 10
    (void)fromRom;
}

uint64_t liveRevision()
{
    return pokehub3ds::session().liveRevision();
}

std::string liveJson()
{
    nuzlocke::Session& s = pokehub3ds::session();
    // Revision vor live() lesen: lieber einmal mehr neu bauen als einen neuen Stand verschlucken
    const uint64_t rev = s.liveRevision() + 1;
    bool active = false;
    const std::string code = activeGameCode(&active);

    std::shared_ptr<const nuzlocke::GameData> data;
    uint64_t dataRev = 0;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        if (g_jsonRevision == rev && g_jsonActive == active && g_jsonCode == code)
            return g_json;
        data = g_data;
        dataRev = g_dataRevision;
    }

    const nuzlocke::Session::Live l = s.live();
    const nuzlocke::GameId game = nuzlocke::identifyGame(code);
    // Edition (Omega Rubin vs. Alpha Saphir) bei Spielstart automatisch nachziehen (Team Magma / Team Aqua)
    if (!game.dataFile.empty() && (!data || data->variant != game.key))
    {
        if (auto switched = originalData(game.dataFile, game.key))
        {
            std::lock_guard<std::mutex> lock(g_mutex);
            if (g_data != switched)
            {
                g_data = switched;
                dataChangedLocked();
            }
            data = g_data;
            dataRev = g_dataRevision;
        }
    }
    const nuzlocke::GameModule* module = code.empty() ? nullptr : nuzlocke::moduleForCode(code);

    std::string state;
    if (!active || code.empty())
        state = "none";
    else if (!module)
        state = "other";
    else
        state = l.status.state == nuzlocke::LiveState::Live   ? "live"
                : l.status.state == nuzlocke::LiveState::Lost ? "lost"
                                                              : "search";

    std::shared_ptr<const nuzlocke::SaveContents> contents;
    if (l.save && data && module && l.save->game == module && data->game == module->key())
        contents = std::make_shared<const nuzlocke::SaveContents>(nuzlocke::readLive(*data, *l.save));

    nlohmann::json out = data ? nuzlocke::views::live(*data, state, l.save.get(), contents.get())
                              : nlohmann::json{{"state", state}};
    out["game"] = {{"code", code}, {"key", game.key}, {"name", game.nameDe}};
    out["data"] = {
        {"gameName", data ? data->gameName : std::string()},
        {"label", "Originaldaten"},
        {"source", "original"},
        {"romAvailable", false},
        {"romSummary", ""},
        {"revision", dataRev},
        {"generation", data ? data->generation : 6},
        {"speciesCount", data ? data->speciesCount() : 0},
        {"spriteBase", data ? data->spriteBase : std::string()},
    };
    out["features"] = featureFlags();

    std::string json = dump(out);
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_dataRevision != dataRev)
        return json;
    g_jsonRevision = rev;
    g_jsonActive = active;
    g_jsonCode = code;
    g_json = json;
    g_contents = std::move(contents);
    g_liveBuild++;
    return json;
}

std::string boxJson(int box)
{
    liveJson();
    std::shared_ptr<const nuzlocke::GameData> data;
    std::shared_ptr<const nuzlocke::SaveContents> contents;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        data = g_data;
        contents = g_contents;
    }
    return data ? dump(nuzlocke::views::box(*data, contents.get(), box)) : "[]";
}

uint64_t runRevision()
{
    return pokehub3ds::session().runRevision();
}

std::string runJson()
{
    nuzlocke::Session& s = pokehub3ds::session();
    liveJson();
    const uint64_t rev = s.runRevision() + 1;
    std::shared_ptr<const nuzlocke::GameData> data;
    std::shared_ptr<const nuzlocke::SaveContents> contents;
    uint64_t build = 0;
    uint64_t dataRev = 0;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        build = g_liveBuild;
        if (g_runRevision == rev && g_runBuild == build)
            return g_runJson;
        data = g_data;
        contents = g_contents;
        dataRev = g_dataRevision;
    }
    if (!data)
        return "{}";

    const std::shared_ptr<const nuzlocke::RunState> run = s.run();
    const nlohmann::json out = {
        {"summary", nuzlocke::views::runSummary(*data, run.get(), contents.get())},
        {"page", nuzlocke::views::runPage(*data, run.get(), contents.get())},
    };
    std::string json = dump(out);
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_dataRevision != dataRev)
        return json;
    g_runRevision = rev;
    g_runBuild = build;
    g_runJson = json;
    return json;
}

std::string runLogJson()
{
    nuzlocke::Session& s = pokehub3ds::session();
    const uint64_t rev = s.runRevision() + 1;
    std::shared_ptr<const nuzlocke::GameData> data;
    uint64_t dataRev = 0;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        if (g_logRevision == rev)
            return g_logJson;
        data = g_data;
        dataRev = g_dataRevision;
    }
    if (!data)
        return "[]";

    const std::shared_ptr<const nuzlocke::RunState> run = s.run();
    std::string json = dump(nuzlocke::views::runLog(*data, run.get()));
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_dataRevision != dataRev)
        return json;
    g_logRevision = rev;
    g_logJson = json;
    return json;
}

uint64_t battleRevision()
{
    return pokehub3ds::session().battleRevision();
}

std::string routesJson()
{
    nuzlocke::Session& s = pokehub3ds::session();
    liveJson();
    const uint64_t rev = s.runRevision() + 1;
    const uint64_t battleRev = s.battleRevision();
    const std::shared_ptr<nuzlocke::duo::Host> host = duoHost();
    const nuzlocke::duo::Host::PartnerBlocks partner =
        host ? host->partnerBlocks() : nuzlocke::duo::Host::PartnerBlocks();
    std::shared_ptr<const nuzlocke::GameData> data;
    std::shared_ptr<const nuzlocke::SaveContents> contents;
    uint64_t build = 0;
    uint64_t dataRev = 0;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        build = g_liveBuild;
        if (g_routesRun == rev && g_routesBuild == build && g_routesBattle == battleRev &&
            g_routesDuo == partner.revision + 1)
            return g_routesJson;
        data = g_data;
        contents = g_contents;
        dataRev = g_dataRevision;
    }
    if (!data)
        return "{}";

    const std::shared_ptr<const nuzlocke::RunState> run = s.run();
    const std::shared_ptr<const nuzlocke::LiveBattle> battle = s.battle();
    std::string json =
        dump(nuzlocke::views::routes(*data, run.get(), contents.get(), battle.get(), &partner.blocked, partner.name));
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_dataRevision != dataRev)
        return json;
    g_routesRun = rev;
    g_routesBuild = build;
    g_routesBattle = battleRev;
    g_routesDuo = partner.revision + 1;
    g_routesJson = json;
    return json;
}

void reviveMon(const std::string& key)
{
    pokehub3ds::session().reviveMon(key);
}

void markDead(const std::string& key)
{
    pokehub3ds::session().markDead(key);
}

std::string viewJson(const std::string& name, const std::string& argsJson)
{
    std::shared_ptr<const nuzlocke::GameData> data;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        data = g_data;
    }
    if (!data)
        return R"({"error":"Spieldaten noch nicht geladen"})";

    nlohmann::json args = nlohmann::json::parse(argsJson, nullptr, false);
    if (args.is_discarded() || !args.is_object())
        args = nlohmann::json::object();

    try
    {
        return dump(nuzlocke::views::call(*data, name, args));
    }
    catch (const std::exception& e)
    {
        nuzlocke::Log::write("Ansicht " + name + " fehlgeschlagen: " + e.what());
        return dump(nlohmann::json{{"error", e.what()}});
    }
}

// ── Duo ─────────────────────────────────────────────────────────────────────────────────────────────────────────

void duoTick(long long nowMs)
{
    std::shared_ptr<nuzlocke::duo::Host> host;
    std::shared_ptr<const nuzlocke::GameData> data;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        host = g_duo;
        data = g_data;
    }
    if (host)
        host->tick(nowMs, &pokehub3ds::session(), data.get(), activeGameCode());
}

std::string duoTakeRequests()
{
    const std::shared_ptr<nuzlocke::duo::Host> host = duoHost();
    std::vector<nuzlocke::duo::Request> requests;
    if (host)
        requests = host->takeRequests();
    nlohmann::json out = nlohmann::json::array();
    for (const nuzlocke::duo::Request& r : requests)
    {
        using Kind = nuzlocke::duo::Request::Kind;
        switch (r.kind)
        {
        case Kind::Http:
            out.push_back({{"k", "http"},
                           {"id", r.id},
                           {"method", r.method},
                           {"url", r.url},
                           {"headers", r.headers},
                           {"body", r.body}});
            break;
        case Kind::WsOpen:
            out.push_back({{"k", "wsOpen"}, {"conn", r.id}, {"url", r.url}});
            break;
        case Kind::WsSend:
            out.push_back({{"k", "wsSend"}, {"conn", r.id}, {"text", r.body}});
            break;
        case Kind::WsClose:
            out.push_back({{"k", "wsClose"}, {"conn", r.id}});
            break;
        }
    }
    return dump(out);
}

#define POKEHUB_DUO_CALL(expr)                                            \
    do                                                                    \
    {                                                                     \
        if (const std::shared_ptr<nuzlocke::duo::Host> host = duoHost())  \
            host->expr;                                                   \
    } while (false)

void duoHttpDone(int id, int status, const std::string& body)
{
    POKEHUB_DUO_CALL(httpDone(id, status, body));
}
void duoWsOpened(int conn)
{
    POKEHUB_DUO_CALL(wsOpened(conn));
}
void duoWsMessage(int conn, const std::string& text)
{
    POKEHUB_DUO_CALL(wsMessage(conn, text));
}
void duoWsClosed(int conn)
{
    POKEHUB_DUO_CALL(wsClosed(conn));
}
void duoCreate()
{
    POKEHUB_DUO_CALL(create());
}
void duoJoin(const std::string& code)
{
    POKEHUB_DUO_CALL(join(code));
}
void duoLeave()
{
    POKEHUB_DUO_CALL(leave());
}
void duoClearError()
{
    POKEHUB_DUO_CALL(clearError());
}

#undef POKEHUB_DUO_CALL

uint64_t duoRevision()
{
    const std::shared_ptr<nuzlocke::duo::Host> host = duoHost();
    return host ? host->revision() : 0;
}

std::string duoPageJson()
{
    const std::shared_ptr<nuzlocke::duo::Host> host = duoHost();
    const auto [data, dataRev] = shownData();
    if (!host || !data)
        return "{}";
    return dump(host->page(*data, dataRev));
}

uint64_t duoLinksRevision()
{
    const std::shared_ptr<nuzlocke::duo::Host> host = duoHost();
    const auto [data, dataRev] = shownData();
    if (!host || !data)
        return 0;
    return host->linksRevision(*data, dataRev);
}

std::string duoLinksJson()
{
    const std::shared_ptr<nuzlocke::duo::Host> host = duoHost();
    const auto [data, dataRev] = shownData();
    if (!host || !data)
        return "null";
    return dump(host->links(*data, dataRev));
}

bool duoLinkAction(const std::string& act, const std::string& a, const std::string& b)
{
    const std::shared_ptr<nuzlocke::duo::Host> host = duoHost();
    return host && host->linkAction(act, a, b);
}

bool duoFateAction(const std::string& act, const std::string& a, const std::string& b)
{
    const std::shared_ptr<nuzlocke::duo::Host> host = duoHost();
    return host && host->fateAction(act, a, b, &pokehub3ds::session());
}

std::string duoPickJson(const std::string& key)
{
    const std::shared_ptr<nuzlocke::duo::Host> host = duoHost();
    const auto [data, dataRev] = shownData();
    (void)dataRev;
    if (!host || !data)
        return "{}";
    return dump(host->pick(*data, key));
}

} // namespace pokehub3ds::android
