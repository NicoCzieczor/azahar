// PokéHub 3DS – eigener Code im Azahar-Fork (GPL-3.0)

#include "pokehub3ds/pokehub3ds.h"

#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstring>
#include <mutex>

#include "core/core.h"
#include "core/hle/kernel/kernel.h"
#include "core/hle/kernel/process.h"
#include "core/hle/kernel/vm_manager.h"
#include "nuzlocke/core/log.h"
#include "nuzlocke/core/ram3ds.h"

namespace pokehub3ds {

namespace {

// Auftrag aus der Oberfläche an den Emu-Thread. Das atomare Flag prüft der Emu-Thread bei jedem Bild (bei 300 %
// Turbo ≈ 180-mal pro Sekunde) – nur wenn es gesetzt ist, wird die Mutex angefasst.
std::atomic<bool> g_pending{false};
std::mutex g_mutex;
SnapshotDone g_done;

// Der Spielprozess: die zuletzt gestartete Anwendung (Title-ID 00040000…). Mit HLE-Systemmodulen gibt es ohnehin
// nur einen Prozess; zur Sicherheit sonst der gerade laufende.
std::shared_ptr<Kernel::Process> findGame(Core::System& system)
{
    std::shared_ptr<Kernel::Process> game;
    for (const auto& process : system.Kernel().GetProcessList())
        if (process && process->codeset && (process->codeset->program_id >> 32) == 0x00040000)
            game = process;
    return game ? game : system.Kernel().GetCurrentProcess();
}

// Kopiert jeden Bereich mit echtem Speicher dahinter. Direkt aus dem Speicher des Bereichs (nicht über
// Memory::ReadBlock): ReadBlock würde dabei Grafikpuffer aus der GPU zurückschreiben lassen – für Spielstand-Daten
// unnötig und ein Eingriff in den Renderer.
std::shared_ptr<nuzlocke::ram3ds::Dump> copyGameMemory(Core::System& system, std::string& error)
{
    const auto process = findGame(system);
    if (!process)
    {
        error = "Kein Spielprozess gefunden";
        return nullptr;
    }
    auto dump = std::make_shared<nuzlocke::ram3ds::Dump>();
    dump->titleId = process->codeset ? process->codeset->program_id : 0;
    dump->unixMs = std::chrono::duration_cast<std::chrono::milliseconds>(
                       std::chrono::system_clock::now().time_since_epoch())
                       .count();
    for (const auto& [base, vma] : process->vm_manager.vma_map)
    {
        if (vma.type != Kernel::VMAType::BackingMemory || vma.size == 0 || !vma.backing_memory)
            continue;
        nuzlocke::ram3ds::Region region;
        region.base = vma.base;
        region.state = static_cast<uint8_t>(vma.meminfo_state);
        region.perms = static_cast<uint8_t>(vma.permissions);
        region.data.resize(vma.size);
        std::memcpy(region.data.data(), vma.backing_memory.GetPtr(), vma.size);
        dump->regions.push_back(std::move(region));
    }
    return dump;
}

void onFrameEnd(Core::System& system)
{
    if (!g_pending.load(std::memory_order_acquire))
        return;
    SnapshotDone done;
    {
        std::lock_guard lock(g_mutex);
        done = std::move(g_done);
        g_done = nullptr;
        g_pending.store(false, std::memory_order_release);
    }
    if (!done)
        return;

    const auto start = std::chrono::steady_clock::now();
    std::string error;
    auto dump = copyGameMemory(system, error);
    if (dump)
    {
        const double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - start).count();
        char text[160];
        std::snprintf(text, sizeof(text), "RAM kopiert: %s, %zu Bereiche, %.1f MB in %.0f ms",
                      gameName(dump->titleId).c_str(), dump->regions.size(), dump->totalBytes() / 1048576.0, ms);
        nuzlocke::Log::write(text);
    }
    done(std::move(dump), std::move(error));
}

} // namespace

void install(Core::System& system)
{
    static bool installed = false;
    if (installed)
        return;
    installed = true;
    system.RegisterWork(Core::WorkPoint::FrameEnd, [&system] { onFrameEnd(system); });
}

bool requestSnapshot(SnapshotDone done)
{
    std::lock_guard lock(g_mutex);
    if (g_pending.load(std::memory_order_acquire))
        return false;
    g_done = std::move(done);
    g_pending.store(true, std::memory_order_release);
    return true;
}

std::string gameName(unsigned long long titleId)
{
    if (titleId == kTitleOR)
        return "Omega Rubin";
    if (titleId == kTitleAS)
        return "Alpha Saphir";
    char hex[24];
    std::snprintf(hex, sizeof(hex), "%016llX", titleId);
    return hex;
}

} // namespace pokehub3ds
