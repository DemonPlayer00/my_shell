#pragma once

#include <QDBusConnection>
#include <QObject>
#include <QVariantList>
#include <qqmlintegration.h>

class KimPanelAdaptor;

class KimPanel : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool available READ available CONSTANT)
    Q_PROPERTY(bool visible READ visible NOTIFY stateChanged)
    Q_PROPERTY(bool lookupVisible READ lookupVisible NOTIFY stateChanged)
    Q_PROPERTY(bool preeditVisible READ preeditVisible NOTIFY stateChanged)
    Q_PROPERTY(bool spotValid READ spotValid NOTIFY stateChanged)
    Q_PROPERTY(QString preedit READ preedit NOTIFY stateChanged)
    Q_PROPERTY(QVariantList candidates READ candidates NOTIFY candidatesChanged)
    Q_PROPERTY(int cursorIndex READ cursorIndex NOTIFY stateChanged)
    Q_PROPERTY(bool hasPrev READ hasPrev NOTIFY stateChanged)
    Q_PROPERTY(bool hasNext READ hasNext NOTIFY stateChanged)
    Q_PROPERTY(qreal spotX READ spotX NOTIFY stateChanged)
    Q_PROPERTY(qreal spotY READ spotY NOTIFY stateChanged)
    Q_PROPERTY(qreal spotWidth READ spotWidth NOTIFY stateChanged)
    Q_PROPERTY(qreal spotHeight READ spotHeight NOTIFY stateChanged)
    Q_PROPERTY(qreal scale READ scale NOTIFY stateChanged)

public:
    explicit KimPanel(QObject* parent = nullptr);
    ~KimPanel() override;

    bool available() const;
    bool visible() const;
    bool lookupVisible() const;
    bool preeditVisible() const;
    bool spotValid() const;
    QString preedit() const;
    QVariantList candidates() const;
    int cursorIndex() const;
    bool hasPrev() const;
    bool hasNext() const;
    qreal spotX() const;
    qreal spotY() const;
    qreal spotWidth() const;
    qreal spotHeight() const;
    qreal scale() const;

    Q_INVOKABLE void selectCandidate(int index);
    Q_INVOKABLE void pageUp();
    Q_INVOKABLE void pageDown();

signals:
    void stateChanged();
    void candidatesChanged();

private slots:
    void onShowLookupTable(bool visible);
    void onShowPreedit(bool visible);
    void onUpdateLookupTableCursor(int index);
    void onUpdatePreeditCaret(int caret);
    void onUpdatePreeditText(QString text, QString attrs);
    void onUpdateAux(QString text, QString attrs);
    void onUpdateSpotLocation(int x, int y);

private:
    friend class KimPanelAdaptor;

    void setSpotRect(int x, int y, int w, int h, double scale = 1.0);
    void setLookupTable(const QStringList& labels, const QStringList& texts, const QStringList& attrs, bool hasPrev, bool hasNext, int cursor);
    void setLookupVisible(bool visible);
    void setPreeditVisible(bool visible);
    void setPreeditText(const QString& text);
    void setPreeditCaret(int caret);
    void setCursorIndex(int index);
    void sendSignal(const QString& member, const QVariantList& args = {});

    QDBusConnection m_bus;
    bool m_available = false;
    bool m_lookupVisible = false;
    bool m_preeditVisible = false;
    bool m_spotValid = false;
    QString m_preedit;
    int m_preeditCaret = 0;
    QVariantList m_candidates;
    int m_cursorIndex = -1;
    bool m_hasPrev = false;
    bool m_hasNext = false;
    qreal m_spotX = 0;
    qreal m_spotY = 0;
    qreal m_spotWidth = 0;
    qreal m_spotHeight = 0;
    qreal m_scale = 1.0;
};
