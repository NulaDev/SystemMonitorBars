import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    property string cfg_themePalette
    property string cfg_themePaletteDefault
    property string cfg_themeSource
    property string cfg_themeSourceDefault
    property bool cfg_matchTheme
    property bool cfg_matchThemeDefault
    property color cfg_bgColor
    property color cfg_bgColorDefault
    property int cfg_bgOpacity
    property int cfg_bgOpacityDefault
    property int cfg_textOpacity
    property int cfg_textOpacityDefault
    property int cfg_cornerRadius
    property int cfg_cornerRadiusDefault
    property bool cfg_outerBox
    property bool cfg_outerBoxDefault
    property int cfg_outerOpacity
    property int cfg_outerOpacityDefault
    property int cfg_outerPadding
    property int cfg_outerPaddingDefault
    property string cfg_fontFamily
    property string cfg_fontFamilyDefault
    property int cfg_fontScale
    property int cfg_fontScaleDefault
    property string cfg_gaugeStyle
    property string cfg_gaugeStyleDefault
    property bool cfg_animations
    property bool cfg_animationsDefault
    property int cfg_graphSeconds
    property int cfg_graphSecondsDefault
    property bool cfg_showTimeLabels
    property bool cfg_showTimeLabelsDefault
    property bool cfg_flowLtr
    property bool cfg_flowLtrDefault

    // Listing every installed font is slow, so it only happens when the font box is opened.
    property bool fontsLoaded: false
    property var fontList: [i18n("System default")].concat(cfg_fontFamily !== "" ? [cfg_fontFamily] : [])
    function loadFonts() {
        if (fontsLoaded) return
        fontsLoaded = true
        fontList = [i18n("System default")].concat(Qt.fontFamilies())
    }

    Kirigami.FormLayout {
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Colours") }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Theme:")
            text: i18n("Match current Plasma theme")
            checked: cfg_matchTheme
            onToggled: cfg_matchTheme = checked
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Theme colours from:")
            enabled: cfg_matchTheme
            readonly property var values: ["scheme", "plasma"]
            model: [i18n("Applied colour scheme (follows Colours & Themes)"), i18n("Plasma style (the shell's own colours)")]
            currentIndex: Math.max(0, values.indexOf(cfg_themeSource))
            onActivated: cfg_themeSource = values[currentIndex]
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Card colours:")
            enabled: cfg_matchTheme
            readonly property var values: ["palette", "accent", "single"]
            model: [i18n("Colours of the colour scheme (different per card)"), i18n("Shades of the scheme's accent colour"), i18n("One colour: the scheme's accent")]
            currentIndex: Math.max(0, values.indexOf(cfg_themePalette))
            onActivated: cfg_themePalette = values[currentIndex]
        }
        QQC2.Label {
            text: i18n("Turn \"Match current Plasma theme\" off to pick your own colour for each card on the Memory, CPU, GPU, Network and Disks pages.")
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        }
        KQuickControls.ColorButton {
            Kirigami.FormData.label: i18n("Card background:")
            enabled: !cfg_matchTheme
            showAlphaChannel: false
            color: cfg_bgColor
            onAccepted: cfg_bgColor = color
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Background opacity:")
            QQC2.Slider {
                from: 0; to: 100; stepSize: 5
                value: cfg_bgOpacity
                onMoved: cfg_bgOpacity = value
            }
            QQC2.Label { text: cfg_bgOpacity + "%" }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Text opacity:")
            QQC2.Slider {
                from: 20; to: 100; stepSize: 5
                value: cfg_textOpacity
                onMoved: cfg_textOpacity = value
            }
            QQC2.Label { text: cfg_textOpacity + "%" }
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Shape") }
        RowLayout {
            Kirigami.FormData.label: i18n("Corner radius:")
            QQC2.Slider {
                from: 0; to: 60; stepSize: 1
                value: cfg_cornerRadius
                onMoved: cfg_cornerRadius = value
            }
            QQC2.Label { text: cfg_cornerRadius + " px" }
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Outer box:")
            text: i18n("Wrap all cards in one big box")
            checked: cfg_outerBox
            onToggled: cfg_outerBox = checked
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Outer box opacity:")
            enabled: cfg_outerBox
            QQC2.Slider {
                from: 0; to: 100; stepSize: 5
                value: cfg_outerOpacity
                onMoved: cfg_outerOpacity = value
            }
            QQC2.Label { text: cfg_outerOpacity + "%" }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Outer box padding:")
            enabled: cfg_outerBox
            QQC2.Slider {
                from: 0; to: 40; stepSize: 1
                value: cfg_outerPadding
                onMoved: cfg_outerPadding = value
            }
            QQC2.Label { text: cfg_outerPadding + " px" }
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Text") }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Font:")
            model: fontList
            onPressedChanged: if (pressed) loadFonts()
            currentIndex: cfg_fontFamily === "" ? 0 : Math.max(0, fontList.indexOf(cfg_fontFamily))
            onActivated: cfg_fontFamily = currentIndex === 0 ? "" : fontList[currentIndex]
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Text size:")
            QQC2.Slider {
                from: 70; to: 130; stepSize: 5
                value: cfg_fontScale
                onMoved: cfg_fontScale = value
            }
            QQC2.Label { text: cfg_fontScale + "%" }
        }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Gauges & graphs") }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Gauge style:")
            readonly property var values: ["arc", "circle", "half", "segments", "needle", "number"]
            model: [i18n("Arc (270\u00b0)"), i18n("Full circle"), i18n("Half circle"), i18n("Segmented arc"), i18n("Needle dial"), i18n("Number only")]
            currentIndex: Math.max(0, values.indexOf(cfg_gaugeStyle))
            onActivated: cfg_gaugeStyle = values[currentIndex]
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Graph timeline:")
            readonly property var values: [15, 30, 45, 60]
            model: [i18n("Last 15 seconds"), i18n("Last 30 seconds"), i18n("Last 45 seconds"), i18n("Last 60 seconds")]
            currentIndex: Math.max(0, values.indexOf(cfg_graphSeconds))
            onActivated: cfg_graphSeconds = values[currentIndex]
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Time axis:")
            text: i18n("Show time axis under graphs")
            checked: cfg_showTimeLabels
            onToggled: cfg_showTimeLabels = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Graph direction:")
            text: i18n("New data enters on the left (flows left to right)")
            checked: cfg_flowLtr
            onToggled: cfg_flowLtr = checked
        }
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Animations:")
            text: i18n("Smooth animations (graph scrolling, gauges, hover, fades)")
            checked: cfg_animations
            onToggled: cfg_animations = checked
        }
    }
}
