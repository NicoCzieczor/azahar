// PokéHub Emu – Teil des melonDS-Forks, GPL-3.0
//
// JSON (nlohmann, aus core/hub_views) ↔ QVariant (für QML). Objekte → QVariantMap, Listen → QVariantList,
// null → QVariant() (in QML undefined, wie vorher bei leeren Box-Plätzen), Ganzzahlen → int (zu groß: qlonglong).

#pragma once

#include <QVariant>
#include <QVariantList>
#include <QVariantMap>

#include "nuzlocke/third_party/nlohmann/json.hpp"

namespace pokehub {

QVariant toVariant(const nlohmann::json& j);
QVariantMap toVariantMap(const nlohmann::json& j);     // kein Objekt → leere Map
QVariantList toVariantList(const nlohmann::json& j);   // keine Liste → leere Liste

// Eingaben aus QML (z. B. für Fangrate/Schaden) → JSON
nlohmann::json toJson(const QVariant& v);

} // namespace pokehub
