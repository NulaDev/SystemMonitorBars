import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property bool cfg_pCpu
    property bool cfg_pCpuDefault
    property bool cfg_pCpuTemp
    property bool cfg_pCpuTempDefault
    property bool cfg_pRam
    property bool cfg_pRamDefault
    property bool cfg_pGpu
    property bool cfg_pGpuDefault
    property bool cfg_pGpuTemp
    property bool cfg_pGpuTempDefault
    property bool cfg_pVram
    property bool cfg_pVramDefault
    property bool cfg_pDown
    property bool cfg_pDownDefault
    property bool cfg_pUp
    property bool cfg_pUpDefault
    property bool cfg_pDisk
    property bool cfg_pDiskDefault
    property bool cfg_pIcons
    property bool cfg_pIconsDefault
    property bool cfg_pLabels
    property bool cfg_pLabelsDefault
    property bool cfg_pSeparators
    property bool cfg_pSeparatorsDefault
    property bool cfg_pColored
    property bool cfg_pColoredDefault
    property bool cfg_pBars
    property bool cfg_pBarsDefault
    property bool cfg_pPulse
    property bool cfg_pPulseDefault
    property int cfg_pFontScale
    property int cfg_pFontScaleDefault
    property int cfg_pSpacing
    property int cfg_pSpacingDefault
    property string cfg_trayStyle
    property string cfg_trayStyleDefault
    property string cfg_trayMetric
    property string cfg_trayMetricDefault
    property string cfg_heroStyle
    property int cfg_dWidth
    property int cfg_dWidthDefault
    property int cfg_dRadius
    property int cfg_dRadiusDefault
    property int cfg_dOpacity
    property int cfg_dOpacityDefault
    property bool cfg_dShowHero
    property bool cfg_dShowHeroDefault
    property bool cfg_dShowVram
    property bool cfg_dShowVramDefault
    property bool cfg_dShowDisk
    property bool cfg_dShowDiskDefault
    property bool cfg_dShowNet
    property bool cfg_dShowNetDefault
    property bool cfg_dShowFooter
    property bool cfg_dShowFooterDefault
    property bool cfg_dDetail
    property bool cfg_dDetailDefault
    property int cfg_dWarn
    property int cfg_dWarnDefault
    property int cfg_dCrit
    property int cfg_dCritDefault
    property bool cfg_dWaves
    property bool cfg_dWavesDefault
    property string cfg_heroStyleDefault
    property bool cfg_popupAnim
    property bool cfg_popupAnimDefault
    property bool cfg_animations
    property bool cfg_animationsDefault

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Panel version (widget sitting in a panel)") }
        QQC2.Label {
            text: i18n("Pick what the panel shows. Each value is a small chip; click the panel to open the full cards as a dropdown. With nothing selected only the icon is shown.")
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Values to show") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("CPU:")
            text: i18n("CPU usage")
            checked: cfg_pCpu
            onToggled: cfg_pCpu = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("")
            text: i18n("CPU temperature")
            checked: cfg_pCpuTemp
            onToggled: cfg_pCpuTemp = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Memory:")
            text: i18n("RAM usage")
            checked: cfg_pRam
            onToggled: cfg_pRam = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("GPU:")
            text: i18n("GPU usage")
            checked: cfg_pGpu
            onToggled: cfg_pGpu = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("")
            text: i18n("GPU temperature")
            checked: cfg_pGpuTemp
            onToggled: cfg_pGpuTemp = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("")
            text: i18n("VRAM usage")
            checked: cfg_pVram
            onToggled: cfg_pVram = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Network:")
            text: i18n("Download speed")
            checked: cfg_pDown
            onToggled: cfg_pDown = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("")
            text: i18n("Upload speed")
            checked: cfg_pUp
            onToggled: cfg_pUp = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Disk:")
            text: i18n("First disk usage")
            checked: cfg_pDisk
            onToggled: cfg_pDisk = checked
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Look") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Icons:")
            text: i18n("Show an icon before each value")
            checked: cfg_pIcons
            onToggled: cfg_pIcons = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Labels:")
            text: i18n("Show a small label (CPU, RAM, GPU) before each value (hidden when icons are on)")
            checked: cfg_pLabels
            onToggled: cfg_pLabels = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Soft glow:")
            text: i18n("Tinted disc behind each dial")
            checked: cfg_pSeparators
            onToggled: cfg_pSeparators = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Load colours:")
            text: i18n("Turn amber above 70% and red above 90%")
            checked: cfg_pColored
            onToggled: cfg_pColored = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Ring gauge:")
            text: i18n("Draw the progress ring around each value")
            checked: cfg_pBars
            onToggled: cfg_pBars = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Warning pulse:")
            text: i18n("Pulse the value above 90%")
            checked: cfg_pPulse
            onToggled: cfg_pPulse = checked
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Text size:")
            QQC2.Slider {
                from: 60; to: 160; stepSize: 5
                value: cfg_pFontScale
                onMoved: cfg_pFontScale = value
            }
            QQC2.Label { text: cfg_pFontScale + "%" }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Space between values:")
            QQC2.Slider {
                from: 0; to: 24; stepSize: 1
                value: cfg_pSpacing
                onMoved: cfg_pSpacing = value
            }
            QQC2.Label { text: cfg_pSpacing + " px" }
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("System tray version") }
        QQC2.Label {
            text: i18n("When the widget lives in the system tray there is only room for one small icon, so it can show a live ring instead.")
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Icon style:")
            readonly property var values: ["ring", "icon"]
            model: [i18n("Live ring with percentage"), i18n("Static icon")]
            currentIndex: Math.max(0, values.indexOf(cfg_trayStyle))
            onActivated: cfg_trayStyle = values[currentIndex]
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Ring shows:")
            readonly property var values: ["highest", "cpu", "ram", "gpu"]
            model: [i18n("Highest of CPU / RAM / GPU"), i18n("CPU"), i18n("RAM"), i18n("GPU")]
            currentIndex: Math.max(0, values.indexOf(cfg_trayMetric))
            onActivated: cfg_trayMetric = values[currentIndex]
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Dropdown: what to show") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Top card:")
            text: i18n("CPU / RAM / GPU overview")
            checked: cfg_dShowHero
            onToggled: cfg_dShowHero = checked
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Top card style:")
            readonly property var values: ["tanks", "gauges", "bars"]
            model: [i18n("Liquid tanks"), i18n("Gauges"), i18n("Neon segment bars")]
            currentIndex: Math.max(0, values.indexOf(cfg_heroStyle))
            onActivated: cfg_heroStyle = values[currentIndex]
        }
        QQC2.Label {
            text: i18n("You can also switch styles right in the dropdown with the small button in the top-right corner of the top card.")
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Tiles:")
            text: i18n("Video memory")
            checked: cfg_dShowVram
            onToggled: cfg_dShowVram = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("")
            text: i18n("Disk")
            checked: cfg_dShowDisk
            onToggled: cfg_dShowDisk = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Network:")
            text: i18n("Network card (shrinks when idle)")
            checked: cfg_dShowNet
            onToggled: cfg_dShowNet = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Footer:")
            text: i18n("Live line at the bottom")
            checked: cfg_dShowFooter
            onToggled: cfg_dShowFooter = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Details:")
            text: i18n("Small detail text (temperatures, RAM used of total, GiB)")
            checked: cfg_dDetail
            onToggled: cfg_dDetail = checked
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Dropdown: look") }
        RowLayout {
            Kirigami.FormData.label: i18n("Width:")
            QQC2.Slider {
                from: 320; to: 600; stepSize: 10
                value: cfg_dWidth
                onMoved: cfg_dWidth = value
            }
            QQC2.Label { text: cfg_dWidth + " px" }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Corner radius:")
            QQC2.Slider {
                from: 0; to: 28; stepSize: 1
                value: cfg_dRadius
                onMoved: cfg_dRadius = value
            }
            QQC2.Label { text: cfg_dRadius + " px" }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Card tint:")
            QQC2.Slider {
                from: 0; to: 250; stepSize: 10
                value: cfg_dOpacity
                onMoved: cfg_dOpacity = value
            }
            QQC2.Label { text: cfg_dOpacity + "%" }
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Waves:")
            text: i18n("Animate the liquid in the tanks")
            checked: cfg_dWaves
            onToggled: cfg_dWaves = checked
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Warning colours (panel and dropdown)") }
        RowLayout {
            Kirigami.FormData.label: i18n("Turn amber at:")
            QQC2.Slider {
                from: 30; to: 95; stepSize: 5
                value: cfg_dWarn
                onMoved: cfg_dWarn = value
            }
            QQC2.Label { text: cfg_dWarn + "%" }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Turn red at:")
            QQC2.Slider {
                from: 50; to: 100; stepSize: 5
                value: cfg_dCrit
                onMoved: cfg_dCrit = value
            }
            QQC2.Label { text: cfg_dCrit + "%" }
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Animation") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Opening animation:")
            text: i18n("Cards fade and slide in one after another when the dropdown opens")
            checked: cfg_popupAnim
            onToggled: cfg_popupAnim = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Animations:")
            text: i18n("Animated numbers, bars and hover (also on Appearance page)")
            checked: cfg_animations
            onToggled: cfg_animations = checked
        }
    }
}
