import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    property bool cfg_showCpu
    property bool cfg_showCpuDefault
    property bool cfg_showIconCpu
    property bool cfg_showIconCpuDefault
    property string cfg_nameCpu
    property string cfg_nameCpuDefault
    property bool cfg_matchTheme
    property bool cfg_matchThemeDefault
    property color cfg_cpuBarColor
    property color cfg_cpuBarColorDefault
    property color cfg_cpuTitleColor
    property color cfg_cpuTitleColorDefault
    property color cfg_cpuDetailColor
    property color cfg_cpuDetailColorDefault
    property int cfg_updateCpu
    property int cfg_updateCpuDefault
    property bool cfg_axisCpu
    property bool cfg_axisCpuDefault

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Card") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Show card:")
            text: i18n("Show this card on the widget")
            checked: cfg_showCpu
            onToggled: cfg_showCpu = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Icon:")
            text: i18n("Show the icon next to the title")
            checked: cfg_showIconCpu
            onToggled: cfg_showIconCpu = checked
        }
        QQC2.TextField {
            Kirigami.FormData.label: i18n("Name:")
            text: cfg_nameCpu
            onTextEdited: cfg_nameCpu = text
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Update rate:")
            readonly property var values: [500, 1000, 1500, 2000, 3000, 5000]
            model: [i18n("0.5 s  (500 ms)"), i18n("1 s"), i18n("1.5 s"), i18n("2 s"), i18n("3 s"), i18n("5 s")]
            currentIndex: Math.max(0, values.indexOf(cfg_updateCpu))
            onActivated: cfg_updateCpu = values[currentIndex]
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Graph:")
            text: i18n("Show min/max scale on the left of the graph")
            checked: cfg_axisCpu
            onToggled: cfg_axisCpu = checked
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
            color: cfg_cpuBarColor
            onAccepted: cfg_cpuBarColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Title & gauge value:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_cpuTitleColor
            onAccepted: cfg_cpuTitleColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Detail text:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_cpuDetailColor
            onAccepted: cfg_cpuDetailColor = color
        }
    }
}
