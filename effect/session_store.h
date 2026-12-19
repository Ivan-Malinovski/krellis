#pragma once
#include "session.h"
#include <QByteArray>
#include <QString>
namespace krellis {
struct SavedCanvas {
    std::string output;
    LayoutDocument document;
    std::map<std::string, WindowIdentity> windows; // panel ID -> first view identity
    std::map<std::string, WindowIdentity> tabs; // additional identities keyed by view ID
};
using SessionSnapshot = std::vector<SavedCanvas>;
QByteArray encodeSession(const SessionSnapshot &session);
std::optional<SessionSnapshot> decodeSession(const QByteArray &bytes, QString *error = nullptr);
}
