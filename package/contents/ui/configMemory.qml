import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    property bool cfg_showMemory
    property bool cfg_showMemoryDefault
    property bool cfg_showIconMemory
    property bool cfg_showIconMemoryDefault
    property string cfg_nameMemory
    property string cfg_nameMemoryDefault
    property bool cfg_matchTheme
    property bool cfg_matchThemeDefault
    property color cfg_memBarColor
    property color cfg_memBarColorDefault
    property color cfg_memTitleColor
    property color cfg_memTitleColorDefault
    property color cfg_memDetailColor
    property color cfg_memDetailColorDefault
    property int cfg_updateMem
    property int cfg_updateMemDefault
    property bool cfg_axisMem
    property bool cfg_axisMemDefault

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Card") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Show card:")
            text: i18n("Show this card on the widget")
            checked: cfg_showMemory
            onToggled: cfg_showMemory = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Icon:")
            text: i18n("Show the icon next to the title")
            checked: cfg_showIconMemory
            onToggled: cfg_showIconMemory = checked
        }
        QQC2.TextField {
            Kirigami.FormData.label: i18n("Name:")
            text: cfg_nameMemory
            onTextEdited: cfg_nameMemory = text
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Update rate:")
            readonly property var values: [500, 1000, 1500, 2000, 3000, 5000]
            model: [i18n("0.5 s  (500 ms)"), i18n("1 s"), i18n("1.5 s"), i18n("2 s"), i18n("3 s"), i18n("5 s")]
            currentIndex: Math.max(0, values.indexOf(cfg_updateMem))
            onActivated: cfg_updateMem = values[currentIndex]
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Graph:")
            text: i18n("Show min/max scale on the left of the graph")
            checked: cfg_axisMem
            onToggled: cfg_axisMem = checked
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
            color: cfg_memBarColor
            onAccepted: cfg_memBarColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Title & gauge value:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_memTitleColor
            onAccepted: cfg_memTitleColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Detail text:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_memDetailColor
            onAccepted: cfg_memDetailColor = color
        }
    }
}
