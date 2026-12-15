// PokéHub Emu – Teil des melonDS-Forks, GPL-3.0

#include "nuzlocke/desktop/PokeHubJson.h"

#include <climits>

#include <QJSValue>

namespace pokehub {

using json = nlohmann::json;

QVariant toVariant(const json& j)
{
    switch (j.type())
    {
    case json::value_t::boolean:
        return j.get<bool>();
    case json::value_t::number_integer:
    {
        const long long v = j.get<long long>();
        return v >= INT_MIN && v <= INT_MAX ? QVariant(int(v)) : QVariant(qlonglong(v));
    }
    case json::value_t::number_unsigned:
    {
        const unsigned long long v = j.get<unsigned long long>();
        return v <= INT_MAX ? QVariant(int(v)) : QVariant(qulonglong(v));
    }
    case json::value_t::number_float:
        return j.get<double>();
    case json::value_t::string:
        return QString::fromStdString(j.get_ref<const std::string&>());
    case json::value_t::array:
        return toVariantList(j);
    case json::value_t::object:
        return toVariantMap(j);
    default:
        return QVariant();
    }
}

QVariantMap toVariantMap(const json& j)
{
    QVariantMap out;
    if (j.is_object())
        for (auto it = j.begin(); it != j.end(); ++it)
            out.insert(QString::fromStdString(it.key()), toVariant(it.value()));
    return out;
}

QVariantList toVariantList(const json& j)
{
    QVariantList out;
    if (j.is_array())
    {
        out.reserve(qsizetype(j.size()));
        for (const json& e : j)
            out.append(toVariant(e));
    }
    return out;
}

json toJson(const QVariant& v)
{
    switch (v.typeId())
    {
    case QMetaType::UnknownType:
    case QMetaType::Nullptr:
        return nullptr;
    case QMetaType::Bool:
        return v.toBool();
    case QMetaType::Int: case QMetaType::Short: case QMetaType::Long: case QMetaType::LongLong:
    case QMetaType::Char: case QMetaType::SChar:
        return v.toLongLong();
    case QMetaType::UInt: case QMetaType::UShort: case QMetaType::ULong: case QMetaType::ULongLong:
    case QMetaType::UChar:
        return v.toULongLong();
    case QMetaType::Double: case QMetaType::Float:
        return v.toDouble();
    case QMetaType::QString:
        return v.toString().toStdString();
    case QMetaType::QVariantMap:
    {
        json out = json::object();
        const QVariantMap m = v.toMap();
        for (auto it = m.begin(); it != m.end(); ++it)
            out[it.key().toStdString()] = toJson(it.value());
        return out;
    }
    case QMetaType::QVariantList:
    case QMetaType::QStringList:
    {
        json out = json::array();
        for (const QVariant& e : v.toList())
            out.push_back(toJson(e));
        return out;
    }
    default:
        break;
    }
    // Aus QML kann auch ein JS-Wert direkt kommen
    if (v.metaType() == QMetaType::fromType<QJSValue>())
        return toJson(v.value<QJSValue>().toVariant());
    if (v.canConvert<QVariantMap>() && v.metaType() == QMetaType::fromType<QVariantHash>())
        return toJson(QVariant(v.toMap()));
    return v.canConvert<QString>() ? json(v.toString().toStdString()) : json(nullptr);
}

} // namespace pokehub
