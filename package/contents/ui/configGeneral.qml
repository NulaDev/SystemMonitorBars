import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    property int cfg_scale
    property int cfg_scaleDefault
    property string cfg_layoutMode
    property string cfg_layoutModeDefault
    property bool cfg_adaptiveSpacing
    property bool cfg_adaptiveSpacingDefault
    property int cfg_cardSpacing
    property int cfg_cardSpacingDefault
    property string cfg_cardOrder
    property string cfg_cardOrderDefault

    readonly property var defaultOrder: ["mem", "cpu", "gpu", "net", "disk"]
    function normalize(str) {
        var saved = (str || "").split(",").filter(function(k) { return defaultOrder.indexOf(k) >= 0 })
        var out = []
        saved.concat(defaultOrder).forEach(function(k) { if (out.indexOf(k) < 0) out.push(k) })
        return out
    }
    property var order: normalize(cfg_cardOrder)
    // choose which card goes into position i; the card that was there swaps places
    function pick(i, cardIndex) {
        var a = order.slice(), key = defaultOrder[cardIndex], j = a.indexOf(key)
        if (j < 0 || j === i) return
        a[j] = a[i]
        a[i] = key
        cfg_cardOrder = a.join(",")
    }

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Size & layout") }
        RowLayout {
            Kirigami.FormData.label: i18n("Size:")
            QQC2.Slider {
                from: 50; to: 250; stepSize: 5
                value: cfg_scale
                onMoved: cfg_scale = value
            }
            QQC2.Label { text: cfg_scale + "%" }
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Layout:")
            readonly property var values: ["adaptive", "vertical", "horizontal"]
            model: [i18n("Adaptive (follows widget size)"), i18n("One column (cards stretch to fill)"), i18n("One row (cards stretch to fill)")]
            currentIndex: Math.max(0, values.indexOf(cfg_layoutMode))
            onActivated: cfg_layoutMode = values[currentIndex]
        }
        QQC2.Label {
            text: i18n("On the desktop the cards always fill the whole widget, so there is no empty space. Adaptive picks the number of columns that fits the widget; One column and One row force that shape. Drag the widget edges in edit mode to change its size; text and bars grow with it, and a very small widget zooms everything out to fit. Use the Size setting for panel and tray use.")
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Card spacing:")
            text: i18n("Adaptive (scales with the widget, Adaptive layout only)")
            checked: cfg_adaptiveSpacing
            onToggled: cfg_adaptiveSpacing = checked
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Space between cards:")
            enabled: !(cfg_adaptiveSpacing && cfg_layoutMode === "adaptive")
            QQC2.Slider {
                from: 0; to: 60; stepSize: 1
                value: cfg_cardSpacing
                onMoved: cfg_cardSpacing = value
            }
            QQC2.Label { text: cfg_cardSpacing + " px" }
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Card positions (or hold and drag a card on the widget)") }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Position 1:")
            model: [i18n("Memory"), i18n("CPU"), i18n("GPU"), i18n("Network"), i18n("Disks")]
            currentIndex: defaultOrder.indexOf(order[0])
            onActivated: function(idx) {
                pick(0, idx)
                currentIndex = Qt.binding(function() { return defaultOrder.indexOf(order[0]) })
            }
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Position 2:")
            model: [i18n("Memory"), i18n("CPU"), i18n("GPU"), i18n("Network"), i18n("Disks")]
            currentIndex: defaultOrder.indexOf(order[1])
            onActivated: function(idx) {
                pick(1, idx)
                currentIndex = Qt.binding(function() { return defaultOrder.indexOf(order[1]) })
            }
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Position 3:")
            model: [i18n("Memory"), i18n("CPU"), i18n("GPU"), i18n("Network"), i18n("Disks")]
            currentIndex: defaultOrder.indexOf(order[2])
            onActivated: function(idx) {
                pick(2, idx)
                currentIndex = Qt.binding(function() { return defaultOrder.indexOf(order[2]) })
            }
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Position 4:")
            model: [i18n("Memory"), i18n("CPU"), i18n("GPU"), i18n("Network"), i18n("Disks")]
            currentIndex: defaultOrder.indexOf(order[3])
            onActivated: function(idx) {
                pick(3, idx)
                currentIndex = Qt.binding(function() { return defaultOrder.indexOf(order[3]) })
            }
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Position 5:")
            model: [i18n("Memory"), i18n("CPU"), i18n("GPU"), i18n("Network"), i18n("Disks")]
            currentIndex: defaultOrder.indexOf(order[4])
            onActivated: function(idx) {
                pick(4, idx)
                currentIndex = Qt.binding(function() { return defaultOrder.indexOf(order[4]) })
            }
        }
    }
}
