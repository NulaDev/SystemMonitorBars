import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    property bool cfg_showGpu
    property bool cfg_showGpuDefault
    property bool cfg_showIconGpu
    property bool cfg_showIconGpuDefault
    property string cfg_nameGpu
    property string cfg_nameGpuDefault
    property bool cfg_matchTheme
    property bool cfg_matchThemeDefault
    property color cfg_gpuBarColor
    property color cfg_gpuBarColorDefault
    property color cfg_gpuTitleColor
    property color cfg_gpuTitleColorDefault
    property color cfg_gpuDetailColor
    property color cfg_gpuDetailColorDefault
    property int cfg_updateGpu
    property int cfg_updateGpuDefault
    property bool cfg_axisGpu
    property bool cfg_axisGpuDefault

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Card") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Show card:")
            text: i18n("Show this card on the widget")
            checked: cfg_showGpu
            onToggled: cfg_showGpu = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Icon:")
            text: i18n("Show the icon next to the title")
            checked: cfg_showIconGpu
            onToggled: cfg_showIconGpu = checked
        }
        QQC2.TextField {
            Kirigami.FormData.label: i18n("Name:")
            text: cfg_nameGpu
            onTextEdited: cfg_nameGpu = text
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Update rate:")
            readonly property var values: [500, 1000, 1500, 2000, 3000, 5000]
            model: [i18n("0.5 s  (500 ms)"), i18n("1 s"), i18n("1.5 s"), i18n("2 s"), i18n("3 s"), i18n("5 s")]
            currentIndex: Math.max(0, values.indexOf(cfg_updateGpu))
            onActivated: cfg_updateGpu = values[currentIndex]
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Graph:")
            text: i18n("Show min/max scale on the left of the graph")
            checked: cfg_axisGpu
            onToggled: cfg_axisGpu = checked
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Colours") }
        QQC2.Label {
            text: i18n("Colours are ignored while \"Match current Plasma theme\" is on (Appearance page).")
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Bars & graph:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_gpuBarColor
            onAccepted: cfg_gpuBarColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Title & gauge value:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_gpuTitleColor
            onAccepted: cfg_gpuTitleColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Detail text:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_gpuDetailColor
            onAccepted: cfg_gpuDetailColor = color
        }
    }
}
