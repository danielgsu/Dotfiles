// Complemento de ksystemstats: publica npu/npu0/usage para Monitor del sistema
#include "npumetrics.h"

#include <KPluginFactory>
#include <QDir>
#include <QFile>
#include <systemstats/SensorContainer.h>
#include <systemstats/SensorObject.h>
#include <systemstats/SensorPlugin.h>
#include <systemstats/SensorProperty.h>

using namespace Qt::StringLiterals;

// gpu_metrics de la tarjeta AMD: se busca por fabricante porque el número de tarjeta cambia
static QString metricsPath()
{
    const QDir drm(u"/sys/class/drm"_s);
    const auto cards = drm.entryList({u"card?"_s}, QDir::Dirs);
    for (const QString &card : cards) {
        const QString device = drm.filePath(card) + u"/device/"_s;
        QFile vendor(device + u"vendor"_s);
        if (vendor.open(QIODevice::ReadOnly) && vendor.readAll().trimmed() == "0x1002") {
            return device + u"gpu_metrics"_s;
        }
    }
    return {};
}

static std::optional<int> readActivity(const QString &path)
{
    QFile file(path);
    if (path.isEmpty() || !file.open(QIODevice::ReadOnly)) {
        return std::nullopt;
    }
    const QByteArray data = file.readAll();
    return npuActivity(reinterpret_cast<const unsigned char *>(data.constData()), data.size());
}

class NpuPlugin : public KSysGuard::SensorPlugin
{
    Q_OBJECT
public:
    NpuPlugin(QObject *parent, const QVariantList &args)
        : SensorPlugin(parent, args)
        , m_path(metricsPath())
    {
        if (!readActivity(m_path)) {
            return;
        }
        auto container = new KSysGuard::SensorContainer(u"npu"_s, u"NPU"_s, this);
        auto npu = new KSysGuard::SensorObject(u"npu0"_s, u"NPU"_s, container);
        m_usage = new KSysGuard::SensorProperty(u"usage"_s, u"Actividad de la NPU"_s, 0, npu);
        m_usage->setShortName(u"NPU"_s);
        m_usage->setUnit(KSysGuard::UnitPercent);
        m_usage->setMin(0);
        m_usage->setMax(100);
    }

    QString providerName() const override
    {
        return u"npu"_s;
    }

    void update() override
    {
        if (m_usage) {
            if (const auto value = readActivity(m_path)) {
                m_usage->setValue(*value);
            }
        }
    }

private:
    const QString m_path;
    KSysGuard::SensorProperty *m_usage = nullptr;
};

K_PLUGIN_CLASS_WITH_JSON(NpuPlugin, "metadata.json")

#include "npuplugin.moc"
