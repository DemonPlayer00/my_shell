#include "kimpanel.hpp"

#include <QDBusAbstractAdaptor>
#include <QDBusMessage>
#include <QDBusObjectPath>
#include <QDebug>
#include <QStringList>

namespace {

constexpr auto kPanelService = "org.kde.impanel";
constexpr auto kPanelPath = "/org/kde/impanel";
constexpr auto kPanelIface = "org.kde.impanel2";
constexpr auto kFcitxService = "org.kde.kimpanel.inputmethod";
constexpr auto kFcitxPath = "/kimpanel";
constexpr auto kFcitxIface = "org.kde.kimpanel.inputmethod";

} // namespace

class KimPanelAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.kde.impanel2")

public:
    explicit KimPanelAdaptor(KimPanel* panel)
        : QDBusAbstractAdaptor(panel)
        , m_panel(panel) {}

public slots:
    void SetSpotRect(int x, int y, int w, int h) {
        m_panel->setSpotRect(x, y, w, h);
    }

    void SetRelativeSpotRect(int x, int y, int w, int h) {
        m_panel->setSpotRect(x, y, w, h);
    }

    void SetRelativeSpotRectV2(int x, int y, int w, int h, double scale) {
        m_panel->setSpotRect(x, y, w, h, scale);
    }

    void SetLookupTable(const QStringList& labels, const QStringList& texts, const QStringList& attrs,
                        bool hasPrev, bool hasNext, int cursor, int /*layout*/) {
        m_panel->setLookupTable(labels, texts, attrs, hasPrev, hasNext, cursor);
    }

private:
    KimPanel* m_panel;
};

KimPanel::KimPanel(QObject* parent)
    : QObject(parent)
    , m_bus(QDBusConnection::sessionBus()) {
    new KimPanelAdaptor(this);

    if (!m_bus.registerObject(kPanelPath, this, QDBusConnection::ExportAdaptors)) {
        qWarning() << "caelestia-ime: failed to register KimPanel object:" << m_bus.lastError().message();
        return;
    }

    if (!m_bus.registerService(kPanelService)) {
        qWarning() << "caelestia-ime: failed to own org.kde.impanel:" << m_bus.lastError().message();
        return;
    }

    m_available = true;

    // fcitx5's KimPanel UI proxy, /kimpanel org.kde.kimpanel.inputmethod.
    m_bus.connect(kFcitxService, kFcitxPath, kFcitxIface, "ShowLookupTable", this,
                  SLOT(onShowLookupTable(bool)));
    m_bus.connect(kFcitxService, kFcitxPath, kFcitxIface, "ShowPreedit", this,
                  SLOT(onShowPreedit(bool)));
    m_bus.connect(kFcitxService, kFcitxPath, kFcitxIface, "UpdateLookupTableCursor", this,
                  SLOT(onUpdateLookupTableCursor(int)));
    m_bus.connect(kFcitxService, kFcitxPath, kFcitxIface, "UpdatePreeditCaret", this,
                  SLOT(onUpdatePreeditCaret(int)));
    m_bus.connect(kFcitxService, kFcitxPath, kFcitxIface, "UpdatePreeditText", this,
                  SLOT(onUpdatePreeditText(QString, QString)));
    m_bus.connect(kFcitxService, kFcitxPath, kFcitxIface, "UpdateAux", this,
                  SLOT(onUpdateAux(QString, QString)));
    m_bus.connect(kFcitxService, kFcitxPath, kFcitxIface, "UpdateSpotLocation", this,
                  SLOT(onUpdateSpotLocation(int, int)));
}

KimPanel::~KimPanel() {
    if (!m_available) return;
    m_bus.unregisterObject(kPanelPath);
    m_bus.unregisterService(kPanelService);
}

bool KimPanel::available() const { return m_available; }
bool KimPanel::visible() const { return m_lookupVisible || m_preeditVisible; }
bool KimPanel::lookupVisible() const { return m_lookupVisible; }
bool KimPanel::preeditVisible() const { return m_preeditVisible; }
bool KimPanel::spotValid() const { return m_spotValid; }
QString KimPanel::preedit() const { return m_preedit; }
QVariantList KimPanel::candidates() const { return m_candidates; }
int KimPanel::cursorIndex() const { return m_cursorIndex; }
bool KimPanel::hasPrev() const { return m_hasPrev; }
bool KimPanel::hasNext() const { return m_hasNext; }
qreal KimPanel::spotX() const { return m_spotX; }
qreal KimPanel::spotY() const { return m_spotY; }
qreal KimPanel::spotWidth() const { return m_spotWidth; }
qreal KimPanel::spotHeight() const { return m_spotHeight; }
qreal KimPanel::scale() const { return m_scale; }

void KimPanel::setSpotRect(int x, int y, int w, int h, double scale) {
    if (m_spotX == x && m_spotY == y && m_spotWidth == w && m_spotHeight == h && m_scale == scale && m_spotValid)
        return;
    m_spotX = x;
    m_spotY = y;
    m_spotWidth = w;
    m_spotHeight = h;
    m_scale = scale > 0 ? scale : 1.0;
    m_spotValid = true;
    emit stateChanged();
}

void KimPanel::setLookupTable(const QStringList& labels, const QStringList& texts, const QStringList& attrs,
                              bool hasPrev, bool hasNext, int cursor) {
    QVariantList candidates;
    candidates.reserve(qMin(labels.size(), texts.size()));
    for (int i = 0; i < qMin(labels.size(), texts.size()); ++i) {
        QVariantMap entry;
        entry.insert("label", labels.at(i));
        entry.insert("text", texts.at(i));
        entry.insert("attr", i < attrs.size() ? attrs.at(i) : QString());
        candidates.append(entry);
    }
    m_candidates = candidates;
    m_hasPrev = hasPrev;
    m_hasNext = hasNext;
    m_cursorIndex = cursor;
    // fcitx normally follows this with ShowLookupTable; showing the table here
    // keeps the panel visible if that signal is delayed or coalesced.
    if (!candidates.isEmpty())
        m_lookupVisible = true;
    emit candidatesChanged();
    emit stateChanged();
}

void KimPanel::setLookupVisible(bool visible) {
    if (m_lookupVisible == visible) return;
    m_lookupVisible = visible;
    emit stateChanged();
}

void KimPanel::setPreeditVisible(bool visible) {
    if (m_preeditVisible == visible) return;
    m_preeditVisible = visible;
    emit stateChanged();
}

void KimPanel::setPreeditText(const QString& text) {
    if (m_preedit == text) return;
    m_preedit = text;
    emit stateChanged();
}

void KimPanel::setPreeditCaret(int caret) {
    if (m_preeditCaret == caret) return;
    m_preeditCaret = caret;
    emit stateChanged();
}

void KimPanel::setCursorIndex(int index) {
    if (m_cursorIndex == index) return;
    m_cursorIndex = index;
    emit stateChanged();
}

void KimPanel::selectCandidate(int index) { sendSignal("SelectCandidate", {index}); }
void KimPanel::pageUp() { sendSignal("LookupTablePageUp"); }
void KimPanel::pageDown() { sendSignal("LookupTablePageDown"); }

void KimPanel::sendSignal(const QString& member, const QVariantList& args) {
    if (!m_available) return;
    auto message = QDBusMessage::createSignal(kPanelPath, "org.kde.impanel", member);
    message.setArguments(args);
    m_bus.send(message);
}

void KimPanel::onShowLookupTable(bool visible) { setLookupVisible(visible); }
void KimPanel::onShowPreedit(bool visible) { setPreeditVisible(visible); }
void KimPanel::onUpdateLookupTableCursor(int index) { setCursorIndex(index); }
void KimPanel::onUpdatePreeditCaret(int caret) { setPreeditCaret(caret); }
void KimPanel::onUpdatePreeditText(QString text, QString /*attrs*/) { setPreeditText(text); }
void KimPanel::onUpdateAux(QString /*text*/, QString /*attrs*/) {}
void KimPanel::onUpdateSpotLocation(int x, int y) {
    setSpotRect(x, y, static_cast<int>(m_spotWidth), static_cast<int>(m_spotHeight), m_scale);
}

#include "kimpanel.moc"
