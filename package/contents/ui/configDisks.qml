import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    property bool cfg_showDisk
    property bool cfg_showDiskDefault
    property bool cfg_showIconDisk
    property bool cfg_showIconDiskDefault
    property string cfg_nameDisk
    property string cfg_nameDiskDefault
    property bool cfg_matchTheme
    property bool cfg_matchThemeDefault
    property color cfg_diskBarColor
    property color cfg_diskBarColorDefault
    property color cfg_diskTitleColor
    property color cfg_diskTitleColorDefault
    property color cfg_diskDetailColor
    property color cfg_diskDetailColorDefault

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Card") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Show card:")
            text: i18n("Show this card on the widget")
            checked: cfg_showDisk
            onToggled: cfg_showDisk = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Icon:")
            text: i18n("Show the icon next to the title")
            checked: cfg_showIconDisk
            onToggled: cfg_showIconDisk = checked
        }
        QQC2.TextField {
            Kirigami.FormData.label: i18n("Name:")
            text: cfg_nameDisk
            onTextEdited: cfg_nameDisk = text
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Colours") }
        QQC2.Label {
            text: i18n("Colours are ignored while \"Match current Plasma theme\" is on (Appearance page).")
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Usage bars:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_diskBarColor
            onAccepted: cfg_diskBarColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Title & disk names:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_diskTitleColor
            onAccepted: cfg_diskTitleColor = color
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Detail text:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_diskDetailColor
            onAccepted: cfg_diskDetailColor = color
        }
    }
}
