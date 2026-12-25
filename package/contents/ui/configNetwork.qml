import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    property bool cfg_showNetwork
    property bool cfg_showNetworkDefault
    property bool cfg_showIconNet
    property bool cfg_showIconNetDefault
    property string cfg_nameNetwork
    property string cfg_nameNetworkDefault
    property bool cfg_matchTheme
    property bool cfg_matchThemeDefault
    property color cfg_netBarColor
    property color cfg_netBarColorDefault
    property color cfg_netTitleColor
    property color cfg_netTitleColorDefault
    property color cfg_netDetailColor
    property color cfg_netDetailColorDefault
    property int cfg_updateNet
    property int cfg_updateNetDefault
    property bool cfg_axisNet
    property bool cfg_axisNetDefault
    property bool cfg_showUpload
    property bool cfg_showUploadDefault
    property bool cfg_netTwoLines
    property bool cfg_netTwoLinesDefault
    property bool cfg_netUpSwitch
    property bool cfg_netUpSwitchDefault
    property string cfg_netUnit
    property string cfg_netUnitDefault
    property string cfg_netPrefix
    property string cfg_netPrefixDefault
    property bool cfg_netScaleAuto
    property bool cfg_netScaleAutoDefault
    property int cfg_netMaxMbps
    property int cfg_netMaxMbpsDefault
    property color cfg_netUpColor
    property color cfg_netUpColorDefault

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Card") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Show card:")
            text: i18n("Show this card on the widget")
            checked: cfg_showNetwork
            onToggled: cfg_showNetwork = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Icon:")
            text: i18n("Show the icon next to the title")
            checked: cfg_showIconNet
            onToggled: cfg_showIconNet = checked
        }
        QQC2.TextField {
            Kirigami.FormData.label: i18n("Name:")
            text: cfg_nameNetwork
            onTextEdited: cfg_nameNetwork = text
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Update rate:")
            readonly property var values: [500, 1000, 1500, 2000, 3000, 5000]
            model: [i18n("0.5 s  (500 ms)"), i18n("1 s"), i18n("1.5 s"), i18n("2 s"), i18n("3 s"), i18n("5 s")]
            currentIndex: Math.max(0, values.indexOf(cfg_updateNet))
            onActivated: cfg_updateNet = values[currentIndex]
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Graph:")
            text: i18n("Show min/max scale on the left of the graph")
            checked: cfg_axisNet
            onToggled: cfg_axisNet = checked
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Upload") }
        QQC2.CheckBox {
            text: i18n("Show upload speed next to download")
            checked: cfg_showUpload
            onToggled: cfg_showUpload = checked
        }
        QQC2.CheckBox {
            text: i18n("Graph: two lines, download and upload at the same time")
            checked: cfg_netTwoLines
            onToggled: cfg_netTwoLines = checked
        }
        QQC2.CheckBox {
            text: i18n("Change the network colour when upload is faster than download")
            checked: cfg_netUpSwitch
            onToggled: cfg_netUpSwitch = checked
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Units") }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Speed units:")
            readonly property var values: ["bytes", "bits"]
            model: [i18n("Bytes per second (KB/s, MB/s)"), i18n("Bits per second (kbit/s, Mbit/s)")]
            currentIndex: Math.max(0, values.indexOf(cfg_netUnit))
            onActivated: cfg_netUnit = values[currentIndex]
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Unit size:")
            readonly property var values: ["auto", "k", "M", "G"]
            model: [i18n("Adaptive (changes with the current speed)"), i18n("Always kilo"), i18n("Always mega"), i18n("Always giga")]
            currentIndex: Math.max(0, values.indexOf(cfg_netPrefix))
            onActivated: cfg_netPrefix = values[currentIndex]
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Gauge scale") }
        QQC2.CheckBox {
            text: i18n("Automatic (full = your recent peak speed, per direction)")
            checked: cfg_netScaleAuto
            onToggled: cfg_netScaleAuto = checked
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: i18n("Fixed scale, connection speed (Mbit/s):")
            enabled: !cfg_netScaleAuto
            from: 1; to: 100000; stepSize: 50; editable: true
            value: cfg_netMaxMbps
            onValueModified: cfg_netMaxMbps = value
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
            color: cfg_netBarColor
            onAccepted: cfg_netBarColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Bars & graph when upload is faster:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_netUpColor
            onAccepted: cfg_netUpColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Title & gauge value:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_netTitleColor
            onAccepted: cfg_netTitleColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Detail text:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_netDetailColor
            onAccepted: cfg_netDetailColor = color
        }
    }
}
