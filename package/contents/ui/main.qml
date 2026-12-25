import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root
    Plasmoid.icon: "utilities-system-monitor"
    toolTipMainText: "System Monitor"
    toolTipSubText: "CPU " + Math.round(num(cpuUse)) + "%" + (cpuTemp.value !== undefined ? "  " + Math.round(num(cpuTemp)) + "\u00b0C" : "")
        + "\nRAM " + Math.round(ramPct()) + "%  (" + gib(num(ramUsed)) + " / " + gib(num(ramTotal)) + " GiB)"
        + "\nGPU " + Math.round(num(gpuUse)) + "%" + (gpuTemp.value !== undefined ? "  " + Math.round(num(gpuTemp)) + "\u00b0C" : "")
        + "\n\u2193 " + speed(num(netDown)) + "   \u2191 " + speed(num(netUp))
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property real s: Plasmoid.configuration.scale / 100
    readonly property real bgAlpha: Plasmoid.configuration.bgOpacity / 100
    readonly property real textAlpha: Plasmoid.configuration.textOpacity / 100
    readonly property string fontFamily: Plasmoid.configuration.fontFamily !== "" ? Plasmoid.configuration.fontFamily : Kirigami.Theme.defaultFont.family
    readonly property real fontScale: Plasmoid.configuration.fontScale / 100
    readonly property int msMem: Math.max(500, Plasmoid.configuration.updateMem)
    readonly property int msCpu: Math.max(500, Plasmoid.configuration.updateCpu)
    readonly property int msGpu: Math.max(500, Plasmoid.configuration.updateGpu)
    readonly property int msNet: Math.max(500, Plasmoid.configuration.updateNet)
    // how many history samples cover `seconds` of graph at a given update rate
    function samplesFor(seconds, ms) { return Math.max(2, Math.round(seconds * 1000 / ms)) }
    // ---- panel / system tray ----
    readonly property bool onDesktop: Plasmoid.location === PlasmaCore.Types.Floating
    readonly property bool inTray: {
        try { return Plasmoid.containment.plasmoid.pluginName === "org.kde.plasma.private.systemtray" }
        catch (e) { return false }
    }
    // ---- panel chips (what the panel version shows; set on the Panel settings page) ----
    function loadColor(p) {
        if (!Plasmoid.configuration.pColored) return tText
        return p >= Plasmoid.configuration.dCrit ? "#f87171" : (p >= Plasmoid.configuration.dWarn ? "#fbbf24" : tText)
    }
    // The panel always uses the same fixed list of pills, so nothing is rebuilt when a value changes.
    readonly property var panelKeys: ["cpu", "ram", "gpu", "net", "disk"]
    function chipData(k) {
        var c = Plasmoid.configuration
        var aCpu = useTheme ? tCpuC : c.cpuBarColor, aRam = useTheme ? tMemC : c.memBarColor
        var aGpu = useTheme ? tGpuC : c.gpuBarColor, aNet = useTheme ? tNetC : c.netBarColor
        var aDsk = useTheme ? tDiskC : c.diskBarColor
        var d = { show: false, kind: k, label: "", pct: 0, v: 0, suf: "%", txt: "", sub: "", accent: tHighlight, stack: false }
        var tc = (cpuTemp.value !== undefined), tg = (gpuTemp.value !== undefined)
        if (k === "cpu") {
            var showT = c.pCpuTemp && tc
            d.show = c.pCpu || showT; d.label = "CPU"; d.accent = aCpu
            if (c.pCpu) { d.v = num(cpuUse); d.pct = d.v; if (showT) d.sub = Math.round(num(cpuTemp)) + "\u00b0" }
            else { d.v = num(cpuTemp); d.suf = "\u00b0"; d.pct = d.v }
        } else if (k === "ram") {
            d.show = c.pRam; d.label = "RAM"; d.accent = aRam
            d.v = ramPct(); d.pct = d.v
        } else if (k === "gpu") {
            var showG = c.pGpuTemp && tg, showV = c.pVram && num(vramTot) > 0
            d.show = c.pGpu || showG || showV; d.label = "GPU"; d.accent = aGpu
            var vp = showV ? num(vramUsed) / num(vramTot) * 100 : 0
            var parts = []
            if (showG) parts.push(Math.round(num(gpuTemp)) + "\u00b0")
            if (showV) parts.push("VRAM " + Math.round(vp) + "%")
            if (c.pGpu) { d.v = num(gpuUse); d.pct = d.v; d.sub = parts.join("  ") }
            else if (showG) { d.v = num(gpuTemp); d.suf = "\u00b0"; d.pct = d.v; d.sub = showV ? "VRAM " + Math.round(vp) + "%" : "" }
            else { d.v = vp; d.pct = vp }
        } else if (k === "net") {
            d.show = c.pDown || c.pUp; d.label = "NET"; d.accent = aNet; d.stack = true; d.v = -1
            var gs = Math.max(1, netGraphScaleB())
            if (c.pDown) { d.txt = "\u2193 " + speed(num(netDown)); if (c.pUp) d.sub = "\u2191 " + speed(num(netUp)) }
            else d.txt = "\u2191 " + speed(num(netUp))
            d.pct = Math.max(c.pDown ? num(netDown) : 0, c.pUp ? num(netUp) : 0) / gs * 100
        } else if (k === "disk") {
            d.show = c.pDisk && disks.length > 0; d.label = "DISK"; d.accent = aDsk
            if (d.show) { d.v = disks[0].pct; d.pct = d.v }
        }
        d.pct = Math.max(0, Math.min(100, d.pct))
        return d
    }
    readonly property bool anyChip: {
        var c = Plasmoid.configuration
        return c.pCpu || c.pCpuTemp || c.pRam || c.pGpu || c.pGpuTemp || c.pVram || c.pDown || c.pUp || c.pDisk
    }
    // plain values for the dropdown (sensor ids are not visible from other files)
    readonly property real vCpu: num(cpuUse)
    readonly property real vGpu: num(gpuUse)
    readonly property real vCpuT: cpuTemp.value !== undefined ? num(cpuTemp) : -1
    readonly property real vGpuT: gpuTemp.value !== undefined ? num(gpuTemp) : -1
    readonly property real vVram: num(vramTot) > 0 ? num(vramUsed) / num(vramTot) * 100 : -1
    readonly property real vVramUsed: num(vramUsed)
    readonly property real vVramTotal: num(vramTot)
    readonly property real vDown: num(netDown)
    readonly property real vUp: num(netUp)
    readonly property real vRamUsed: num(ramUsed)
    readonly property real vRamTotal: num(ramTotal)
    readonly property string heroStyle: Plasmoid.configuration.heroStyle
    function setHeroStyle(s) { Plasmoid.configuration.heroStyle = s }
    readonly property color netUpAccent: useTheme ? tNetUpC : Plasmoid.configuration.netUpColor
    // one minute and a half of history (1 sample / s) for the dropdown graph
    property var hCpu: []
    property var hRam: []
    property var hGpu: []
    property var hVram: []
    property var hDown: []
    property var hUp: []
    function pushH(arr, v) { var a = arr.concat([v]); return a.length > 90 ? a.slice(a.length - 90) : a }
    Timer {
        interval: 1000
        repeat: true
        running: !root.onDesktop
        onTriggered: {
            root.hCpu = root.pushH(root.hCpu, root.num(root.cpuUse))
            root.hRam = root.pushH(root.hRam, root.ramPct())
            root.hGpu = root.pushH(root.hGpu, root.num(root.gpuUse))
            root.hVram = root.pushH(root.hVram, root.vVram < 0 ? 0 : root.vVram)
            root.hDown = root.pushH(root.hDown, root.num(root.netDown))
            root.hUp = root.pushH(root.hUp, root.num(root.netUp))
        }
    }
    // tray icon ring: the value shown inside it
    readonly property real trayPct: {
        var c = num(cpuUse), r = ramPct(), g = num(gpuUse)
        switch (Plasmoid.configuration.trayMetric) {
        case "cpu": return c
        case "ram": return r
        case "gpu": return g
        default: return Math.max(c, r, g)
        }
    }
    readonly property bool anim: Plasmoid.configuration.animations
    readonly property bool outerBox: Plasmoid.configuration.outerBox
    readonly property real pad: outerBox ? Plasmoid.configuration.outerPadding : 0
    readonly property bool useTheme: Plasmoid.configuration.matchTheme

    // ---- theme colours ----
    // Plasma widgets normally get colours from the Plasma style, which can differ from the colour scheme you
    // applied (global themes like Catppuccin set both). "Colour scheme" mode reads the applied scheme from
    // kdeglobals every few seconds so the widget follows it; "Plasma style" uses the shell's own colours.
    readonly property bool schemeMode: Plasmoid.configuration.themeSource === "scheme"
    property var scheme: ({})
    function rgb(s) {
        var p = String(s).trim().split(",")
        if (p.length < 3) return null
        var c = Qt.rgba(Number(p[0]) / 255, Number(p[1]) / 255, Number(p[2]) / 255, 1)
        return isNaN(c.r) || isNaN(c.g) || isNaN(c.b) ? null : c
    }
    readonly property color tBg: schemeMode && scheme.bg ? scheme.bg : Kirigami.Theme.backgroundColor
    readonly property color tText: schemeMode && scheme.text ? scheme.text : Kirigami.Theme.textColor
    readonly property color tHighlight: schemeMode && scheme.highlight ? scheme.highlight : Kirigami.Theme.highlightColor
    // Each metric gets its own colour, all derived from the theme's highlight colour by turning its hue,
    // so they stay different from each other and still change with the theme.
    function hueShift(c, d) {
        var h = (c.hslHue + d) % 1
        if (h < 0) h += 1
        return Qt.hsla(h, Math.max(0.45, c.hslSaturation), Math.max(0.55, Math.min(0.68, c.hslLightness)), 1)
    }
    readonly property string palette: Plasmoid.configuration.themePalette
    readonly property color tLink: schemeMode && scheme.link ? scheme.link : Kirigami.Theme.linkColor
    readonly property color tVisited: schemeMode && scheme.visited ? scheme.visited : Kirigami.Theme.visitedLinkColor
    readonly property color tPositive: schemeMode && scheme.positive ? scheme.positive : Kirigami.Theme.positiveTextColor
    readonly property color tNegative: schemeMode && scheme.negative ? scheme.negative : Kirigami.Theme.negativeTextColor
    readonly property color tActive: schemeMode && scheme.active ? scheme.active : Kirigami.Theme.activeTextColor
    function cdist(a, b) { return Math.abs(a.r - b.r) + Math.abs(a.g - b.g) + Math.abs(a.b - b.b) }
    // first candidate that differs clearly from the colours already used (so two cards never share a colour)
    function firstDistinct(cands, used) {
        for (var i = 0; i < cands.length; i++) {
            var ok = true
            for (var j = 0; j < used.length; j++) if (cdist(cands[i], used[j]) < 0.3) { ok = false; break }
            if (ok) return cands[i]
        }
        return hueShift(cands[0], 0.5)
    }
    // palette "palette": real colours of the applied colour scheme (accent, visited, positive, link, neutral)
    // palette "accent": shades made by turning the hue of the accent colour
    // palette "single": everything in the accent colour
    readonly property color tCpuC: tHighlight
    readonly property color tMemC: palette === "single" ? tHighlight : (palette === "accent" ? hueShift(tHighlight, 1 / 3) : firstDistinct([tVisited, tNegative, tActive], [tCpuC]))
    readonly property color tGpuC: palette === "single" ? tHighlight : (palette === "accent" ? hueShift(tHighlight, 2 / 3) : firstDistinct([tPositive, tActive, tLink], [tCpuC, tMemC]))
    readonly property color tNetC: palette === "single" ? tHighlight : (palette === "accent" ? hueShift(tHighlight, 1 / 6) : firstDistinct([tLink, tActive, tNegative, tVisited], [tCpuC, tMemC, tGpuC]))
    readonly property color tDiskC: palette === "single" ? tHighlight : (palette === "accent" ? hueShift(tHighlight, 0.5) : firstDistinct([tNeutral, tNegative, tActive], [tCpuC, tMemC, tGpuC, tNetC]))
    readonly property color tNetUpC: palette === "single" ? tNeutral : firstDistinct([tNeutral, tNegative, tActive], [tNetC])
    readonly property color tNeutral: schemeMode && scheme.neutral ? scheme.neutral : Kirigami.Theme.neutralTextColor
    P5Support.DataSource {
        engine: "executable"
        interval: 5000
        connectedSources: root.useTheme && root.schemeMode ? ["kreadconfig6 --file kdeglobals --group Colors:View --key BackgroundNormal; kreadconfig6 --file kdeglobals --group Colors:View --key ForegroundNormal; kreadconfig6 --file kdeglobals --group Colors:Selection --key BackgroundNormal; kreadconfig6 --file kdeglobals --group Colors:View --key ForegroundNeutral; kreadconfig6 --file kdeglobals --group Colors:View --key ForegroundLink; kreadconfig6 --file kdeglobals --group Colors:View --key ForegroundVisited; kreadconfig6 --file kdeglobals --group Colors:View --key ForegroundPositive; kreadconfig6 --file kdeglobals --group Colors:View --key ForegroundNegative; kreadconfig6 --file kdeglobals --group Colors:View --key ForegroundActive"] : []
        onNewData: function(source, data) {
            var l = String(data["stdout"] || "").trim().split("\n")
            var o = { bg: root.rgb(l[0]), text: root.rgb(l[1]), highlight: root.rgb(l[2]), neutral: root.rgb(l[3]),
                      link: root.rgb(l[4]), visited: root.rgb(l[5]), positive: root.rgb(l[6]), negative: root.rgb(l[7]), active: root.rgb(l[8]) }
            if (!o.bg || !o.text || !o.highlight) return
            if (!o.neutral) o.neutral = Kirigami.Theme.neutralTextColor
            var old = root.scheme
            function same(a, b) { return (a ? a.toString() : "") === (b ? b.toString() : "") }
            if (old.bg && same(old.bg, o.bg) && same(old.text, o.text) && same(old.highlight, o.highlight) && same(old.neutral, o.neutral)
                && same(old.link, o.link) && same(old.visited, o.visited) && same(old.positive, o.positive) && same(old.negative, o.negative) && same(old.active, o.active)) return
            root.scheme = o
        }
    }
    readonly property bool flowLtr: Plasmoid.configuration.flowLtr

    // ---- Sensor IDs (edit here if your hardware uses different ones) ----
    readonly property string idRamUsed:  "memory/physical/used"
    readonly property string idRamTotal: "memory/physical/total"
    readonly property string idCpuUse:   "cpu/all/usage"
    readonly property string idCpuTemp:  "cpu/all/averageTemperature"
    readonly property string idGpuUse:   "gpu/gpu0/usage"
    readonly property string idGpuTemp:  "gpu/gpu0/temperature"
    readonly property string idVramUsed: "gpu/gpu0/usedVram"
    readonly property string idVramTot:  "gpu/gpu0/totalVram"
    readonly property string idNetDown:  "network/all/download"
    readonly property string idNetUp:    "network/all/upload"

    Sensors.Sensor { id: ramUsed;  sensorId: root.idRamUsed; updateRateLimit: root.msMem }
    Sensors.Sensor { id: ramTotal; sensorId: root.idRamTotal; updateRateLimit: root.msMem }
    Sensors.Sensor { id: cpuUse;   sensorId: root.idCpuUse; updateRateLimit: root.msCpu }
    Sensors.Sensor { id: cpuTemp;  sensorId: root.idCpuTemp; updateRateLimit: root.msCpu }
    Sensors.Sensor { id: gpuUse;   sensorId: root.idGpuUse; updateRateLimit: root.msGpu }
    Sensors.Sensor { id: gpuTemp;  sensorId: root.idGpuTemp; updateRateLimit: root.msGpu }
    Sensors.Sensor { id: vramUsed; sensorId: root.idVramUsed; updateRateLimit: root.msGpu }
    Sensors.Sensor { id: vramTot;  sensorId: root.idVramTot; updateRateLimit: root.msGpu }
    Sensors.Sensor { id: netDown;  sensorId: root.idNetDown; updateRateLimit: root.msNet }
    Sensors.Sensor { id: netUp;    sensorId: root.idNetUp; updateRateLimit: root.msNet }

    function num(x) { var v = Number(x.value); return isNaN(v) ? 0 : v }
    function gib(b) { return (b / 1073741824).toFixed(1) }
    function ramPct() { return num(ramTotal) > 0 ? num(ramUsed) / num(ramTotal) * 100 : 0 }
    // Network speed text. b = bytes per second. Units: bytes (1024 steps) or bits (1000 steps);
    // the prefix (k / M / G) follows the current speed unless a fixed one is chosen.
    function speed(b) {
        var bits = Plasmoid.configuration.netUnit === "bits"
        var v = bits ? b * 8 : b
        var step = bits ? 1000 : 1024
        var pf = Plasmoid.configuration.netPrefix
        var i = pf === "k" ? 1 : (pf === "M" ? 2 : (pf === "G" ? 3 : 0))
        if (pf === "auto") {
            // v is in plain units here: k below 1 M, M below 1 G, G above
            i = v >= step * step * step ? 3 : (v >= step * step ? 2 : 1)
        }
        var x = v / Math.pow(step, i)
        var txt = x >= 100 || i === 1 ? x.toFixed(0) : x.toFixed(1)
        var pre = ["", "k", "M", "G"][i]
        if (bits) return txt + " " + pre + "bit/s"
        return txt + " " + pre.toUpperCase() + "B/s"
    }
    // Which direction is busier. A small dead band stops the colour flickering when both are close.
    property bool upFaster: false
    function updateDir() {
        var d = num(netDown), u = num(netUp)
        if (u > d * 1.15 + 2048) upFaster = true
        else if (d > u * 1.15 + 2048) upFaster = false
    }
    Connections { target: netDown; function onValueChanged() { root.updateDir() } }
    Connections { target: netUp; function onValueChanged() { root.updateDir() } }
    readonly property bool upActive: upFaster && Plasmoid.configuration.netUpSwitch
    // Network gauge/graph scale (bytes per second that counts as 100 %).
    // Auto: each direction has its own recent peak (decaying slowly, half-life about 6 min), so a
    // slow upload line fills its gauge just like a fast download does. The floor is 1 MB/s for
    // download and 256 KB/s for upload. The gauge and graph use the busier direction.
    // Fixed: the connection speed from the settings.
    property real netPeakDown: 0
    property real netPeakUp: 0
    Timer {
        interval: root.msNet; running: Plasmoid.configuration.netScaleAuto; repeat: true
        onTriggered: {
            var k = Math.pow(0.998, root.msNet / 1000)
            root.netPeakDown = Math.max(root.num(netDown), root.netPeakDown * k)
            root.netPeakUp = Math.max(root.num(netUp), root.netPeakUp * k)
        }
    }
    // value and scale of the direction that is busier right now
    function netActiveValue() { return upFaster ? num(netUp) : num(netDown) }
    function netScaleB() {
        if (!Plasmoid.configuration.netScaleAuto) return Plasmoid.configuration.netMaxMbps * 125000
        if (upFaster) return Math.max(262144, netPeakUp, num(netUp))
        return Math.max(1048576, netPeakDown, num(netDown))
    }
    // two-line graph: one shared scale so both lines can be compared (the larger of the two)
    function netGraphScaleB() {
        if (!Plasmoid.configuration.netScaleAuto) return Plasmoid.configuration.netMaxMbps * 125000
        return Math.max(1048576, netPeakDown, num(netDown), 262144, netPeakUp, num(netUp))
    }
    readonly property bool netTwo: Plasmoid.configuration.netTwoLines
    function netPct() { return Math.min(100, netActiveValue() / netScaleB() * 100) }

    // ---- Disks (via df) ----
    property var disks: []
    property string lastDf: ""
    property string diskKey: ""
    function diskSize(b) {
        if (b >= 1099511627776) return (b / 1099511627776).toFixed(1) + " TiB"
        return (b / 1073741824).toFixed(0) + " GiB"
    }
    function diskLabel(path) {
        if (path === "/") return "Root"
        var parts = path.split("/").filter(function(x) { return x.length > 0 })
        return parts.length > 0 ? parts[parts.length - 1] : path
    }
    function parseDf(out) {
        var lines = out.trim().split("\n"), res = [], seen = {}
        var wanted = Plasmoid.configuration.diskMounts.split(",")
            .map(function(x) { return x.trim() }).filter(function(x) { return x.length > 0 })
        for (var i = 1; i < lines.length; i++) {
            var f = lines[i].trim().split(/\s+/)
            if (f.length < 4) continue
            var src = f[0], tgt = f[1], size = Number(f[2]), used = Number(f[3])
            if (!(size > 0)) continue
            if (wanted.length > 0) {
                if (wanted.indexOf(tgt) < 0) continue
            } else {
                if (/^\/(boot|efi|run|sys|proc|dev|snap)(\/|$)/.test(tgt)) continue
                if (/^\/var\/lib\/(docker|containers|flatpak)/.test(tgt)) continue
                if (seen[src]) continue
            }
            seen[src] = true
            res.push({ name: diskLabel(tgt), used: used, total: size, pct: used / size * 100 })
        }
        // Only touch the list when something you can see has changed (the text shows whole GiB and
        // whole percent), so the card and its bars stay still while usage drifts by a few KB.
        var key = res.map(function(d) { return d.name + "|" + diskSize(d.used) + "|" + diskSize(d.total) + "|" + Math.round(d.pct) }).join(";")
        if (key === diskKey) return
        diskKey = key
        disks = res
    }
    P5Support.DataSource {
        engine: "executable"
        interval: 30000
        connectedSources: ["df -B1 -x tmpfs -x devtmpfs -x squashfs -x efivarfs -x overlay --output=source,target,size,used"]
        onNewData: function(source, data) {
            root.lastDf = data["stdout"] || ""
            root.parseDf(root.lastDf)
        }
    }
    Connections {
        target: Plasmoid.configuration
        function onDiskMountsChanged() { root.diskKey = ""; root.parseDf(root.lastDf) }
    }

    // panel dial: soft disc + progress ring + number in the middle
    component Dial: Item {
        id: dl
        property real size: 24
        property real fill: 0
        property real shown: 0
        property color accent: "white"
        property color vcol: "white"
        property string suffix: ""
        property bool pulse: false
        property bool showNumber: true
        width: size; height: size
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            visible: Plasmoid.configuration.pSeparators
            color: Qt.alpha(dl.accent, 0.13)
        }
        Canvas {
            id: ringC
            anchors.fill: parent
            visible: Plasmoid.configuration.pBars
            antialiasing: true
            property real f: dl.fill
            property color col: dl.accent
            onFChanged: requestPaint()
            onColChanged: requestPaint()
            onWidthChanged: requestPaint()
            Connections { target: root; function onTTextChanged() { ringC.requestPaint() } }
            onPaint: {
                var g = getContext("2d"); g.reset()
                if (width <= 0) return
                var lw = Math.max(2, width * 0.12), r = (width - lw) / 2, cx = width / 2
                g.lineWidth = lw; g.lineCap = "round"
                g.strokeStyle = Qt.alpha(root.tText, 0.18)
                g.beginPath(); g.arc(cx, cx, r, 0, 2 * Math.PI); g.stroke()
                if (f < 0.5) return
                g.strokeStyle = col
                g.beginPath(); g.arc(cx, cx, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(100, f) / 100); g.stroke()
            }
        }
        Text {
            id: numT
            visible: dl.showNumber
            anchors.centerIn: parent
            text: Math.round(dl.shown) + dl.suffix
            color: dl.vcol
            font.family: root.fontFamily
            font.bold: true
            font.pixelSize: Math.max(7, Math.round(dl.width * (text.length > 2 ? 0.34 : 0.44) * Plasmoid.configuration.pFontScale / 100))
            SequentialAnimation on opacity {
                running: root.anim && dl.pulse
                loops: Animation.Infinite
                NumberAnimation { to: 0.5; duration: 650; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutSine }
                onRunningChanged: if (!running) numT.opacity = 1
            }
        }
    }

    component IconGlyph: Canvas {
        id: ig
        property string kind
        property color tint: "white"
        property real unit: 16 * root.s
        implicitWidth: unit
        implicitHeight: unit
        Layout.preferredWidth: unit
        Layout.preferredHeight: unit
        antialiasing: true
        onTintChanged: requestPaint()
        onKindChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset()
            if (width <= 0) return
            c.scale(width / 24, height / 24)
            c.strokeStyle = ig.tint; c.fillStyle = ig.tint
            c.lineWidth = 1.8; c.lineCap = "round"; c.lineJoin = "round"
            function rr(x, y, w, h, r) {
                c.beginPath(); c.moveTo(x + r, y); c.lineTo(x + w - r, y)
                c.arcTo(x + w, y, x + w, y + r, r); c.lineTo(x + w, y + h - r)
                c.arcTo(x + w, y + h, x + w - r, y + h, r); c.lineTo(x + r, y + h)
                c.arcTo(x, y + h, x, y + h - r, r); c.lineTo(x, y + r)
                c.arcTo(x, y, x + r, y, r); c.closePath(); c.stroke()
            }
            function ln(x1, y1, x2, y2) { c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.stroke() }
            function pl(a) {
                c.beginPath(); c.moveTo(a[0], a[1])
                for (var i = 2; i < a.length; i += 2) c.lineTo(a[i], a[i + 1])
                c.stroke()
            }
            function ci(x, y, r, f) { c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); if (f) c.fill(); else c.stroke() }
            if (kind === "cpu") {
                rr(6.5, 6.5, 11, 11, 2); rr(9.7, 9.7, 4.6, 4.6, 0.8)
                var p = [9.5, 12, 14.5]
                for (var i = 0; i < 3; i++) {
                    ln(p[i], 6.5, p[i], 3.5); ln(p[i], 17.5, p[i], 20.5)
                    ln(6.5, p[i], 3.5, p[i]); ln(17.5, p[i], 20.5, p[i])
                }
            } else if (kind === "ram") {
                rr(2, 7, 20, 10, 1.6)
                rr(5, 10, 3, 4, 0.5); rr(10.5, 10, 3, 4, 0.5); rr(16, 10, 3, 4, 0.5)
                var x = [6, 10, 14, 18]
                for (var j = 0; j < 4; j++) ln(x[j], 17, x[j], 20)
            } else if (kind === "gpu") {
                rr(2, 5.5, 20, 11.5, 2)
                ci(9, 11.25, 3.6, false); ci(9, 11.25, 0.9, true)
                ln(15.5, 9, 19, 9); ln(15.5, 13.5, 19, 13.5)
                ln(5, 17, 5, 19.5); ln(8, 17, 8, 19.5); ln(11, 17, 11, 19.5)
            } else if (kind === "net") {
                ln(8, 5, 8, 19); pl([4.5, 15.5, 8, 19, 11.5, 15.5])
                ln(16, 19, 16, 5); pl([12.5, 8.5, 16, 5, 19.5, 8.5])
            } else if (kind === "disk") {
                rr(3, 5, 18, 14, 2.5); ln(3, 14, 21, 14)
                ln(6.5, 16.6, 10.5, 16.6); ci(17.5, 16.6, 1, true)
            }
        }
    }

    component DiskCard: Rectangle {
        id: dcard
        // text/gauge zoom: in the adaptive layout everything grows with the card.
        // natH is a fixed estimate (never measured from the content), so zoom cannot feed back into it.
        readonly property real natH: Math.round(root.s * (32 + 6 + Math.max(14, 13 * root.fontScale * 1.4)
                                    + (disks.length === 0 ? 6 + 12 * root.fontScale * 1.4
                                                          : disks.length * (6 + 3 + 6 + 11 * root.fontScale * 1.4))))
        readonly property real zoom: root.adaptiveLayout ? Math.max(0.6, Math.min(3, Math.min(width / (320 * root.s), height / Math.max(1, natH)))) : 1
        readonly property real s: root.s * zoom
        property string title
        property color accent: root.tHighlight
        property color titleColor: root.tText
        property color detailColor: root.tText
        property var disks: []

        implicitWidth: 320 * root.s
        implicitHeight: natH
        radius: Math.min(Plasmoid.configuration.cornerRadius, height / 2)
        color: root.useTheme ? Qt.alpha(root.tBg, root.bgAlpha) : Qt.alpha(Plasmoid.configuration.bgColor, root.bgAlpha)
        border.width: 1
        border.color: dhover.hovered ? Qt.alpha(dcard.accent, 0.50) : Qt.alpha(dcard.detailColor, 0.10)
        Behavior on border.color { enabled: root.anim; ColorAnimation { duration: 180 } }
        HoverHandler { id: dhover }

        ColumnLayout {
            id: col
            anchors { fill: parent; margins: 16 * dcard.s }
            spacing: 6 * dcard.s
            RowLayout {
                spacing: 6 * dcard.s
                IconGlyph {
                    unit: 14 * dcard.s
                    visible: Plasmoid.configuration.showIconDisk
                    kind: "disk"
                    tint: Qt.alpha(dcard.titleColor, root.textAlpha)
                }
                Text {
                    text: dcard.title
                    color: Qt.alpha(dcard.titleColor, root.textAlpha)
                    font.family: root.fontFamily; font.pixelSize: 13 * dcard.s * root.fontScale; font.bold: true
                }
            }
            Text {
                visible: dcard.disks.length === 0
                text: "No disks found"
                color: Qt.alpha(dcard.detailColor, 0.65 * root.textAlpha)
                font.family: root.fontFamily; font.pixelSize: 12 * dcard.s * root.fontScale
            }
            Repeater {
                model: dcard.disks
                delegate: ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 3 * dcard.s
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: modelData.name
                            color: Qt.alpha(dcard.titleColor, root.textAlpha)
                            font.family: root.fontFamily; font.pixelSize: 11 * dcard.s * root.fontScale; font.bold: true
                            Layout.fillWidth: true; elide: Text.ElideMiddle
                        }
                        Text {
                            text: root.diskSize(modelData.used) + " / " + root.diskSize(modelData.total)
                                  + "  ·  " + Math.round(modelData.pct) + "%"
                            color: Qt.alpha(dcard.detailColor, 0.85 * root.textAlpha)
                            font.family: root.fontFamily; font.pixelSize: 11 * dcard.s * root.fontScale
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 6 * dcard.s
                        radius: height / 2
                        color: Qt.alpha(dcard.detailColor, 0.14)
                        Rectangle {
                            width: Math.max(parent.height, parent.width * Math.min(100, modelData.pct) / 100)
                            Behavior on width { enabled: root.anim; NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                            height: parent.height
                            radius: height / 2
                            color: dcard.accent
                        }
                    }
                }
            }
        }
    }

    component StatCard: Rectangle {
        id: card
        property string title
        property string detail
        property bool showIcon: true
        property int updateMs: 1000
        property bool showAxis: false
        property string axisKind: "pct"
        property real axisLo: 0
        Behavior on axisLo { enabled: root.anim; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        onAxisLoChanged: spark.requestPaint()
        // 1 -> 0 between samples: shifts the line so it slides instead of jumping
        property real scroll: 0
        onScrollChanged: spark.requestPaint()
        NumberAnimation { id: scrollAnim; target: card; property: "scroll"; from: 1; to: 0; duration: card.updateMs; easing.type: Easing.Linear }
        property real axisHi: 100
        Behavior on axisHi { enabled: root.anim; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        onAxisHiChanged: spark.requestPaint()
        property string iconKind
        property string extra
        // network card: download and upload shown side by side, the busier one highlighted
        property string downText: ""
        property string upText: ""
        property bool upFaster: false
        property color upColor: accent
        readonly property bool dual: upText !== "" || downText !== ""
        property string centerText: Math.round(shown) + "%"
        // gauge grows to fill the card height; k scales stroke and text with it
        readonly property string gaugeStyle: Plasmoid.configuration.gaugeStyle
        readonly property real textDy: gaugeStyle === "half" ? gaugeSize * 0.07 : (gaugeStyle === "needle" ? gaugeSize * 0.24 : 0)
        readonly property real textBoxW: gaugeStyle === "number" ? 0.95 : (gaugeStyle === "circle" ? 0.70 : 0.60)
        readonly property real textBoxH: gaugeStyle === "number" ? 0.70 : ((gaugeStyle === "half" || gaugeStyle === "needle") ? 0.30 : 0.50)
        readonly property real textScale: gaugeStyle === "number" ? 1.35 : (gaugeStyle === "needle" ? 0.75 : (gaugeStyle === "half" ? 0.85 : 1.0))
        onGaugeStyleChanged: ring.requestPaint()
        readonly property real gaugeSize: Math.max(48 * s, Math.min(height - 36 * s, width * 0.38))
        readonly property real k: gaugeSize / (88 * s)
        property color accent
        property real usage: 0
        // what goes into the graph history, and the raw value that equals 100 %
        // (for most cards that is just the percentage; the network card stores real speeds)
        property real histValue: usage
        property real histScale: 100
        // the gauge follows `shown`, which glides toward the real reading
        property real shown: usage
        Behavior on shown { enabled: root.anim; NumberAnimation { duration: Math.min(card.updateMs, 700); easing.type: Easing.OutCubic } }
        onShownChanged: ring.requestPaint()
        property real temp: -1
        property var history: []
        // two-line graph (network): a second series, drawn in its own colour
        property bool dualLines: false
        property real histValue2: 0
        property var history2: []
        property color lineColor: accent
        property color line2Color: accent
        // natural height at normal size; in the adaptive layout everything zooms with the card
        readonly property real natH: (128 + (Plasmoid.configuration.showTimeLabels ? 14 : 0)) * root.s
        readonly property real zoom: root.adaptiveLayout ? Math.max(0.6, Math.min(3, Math.min(width / (320 * root.s), height / natH))) : 1
        readonly property real s: root.s * zoom
        property color titleColor: root.tText
        property color detailColor: root.tText

        implicitWidth: 320 * root.s
        implicitHeight: natH
        radius: Math.min(Plasmoid.configuration.cornerRadius, height / 2)
        color: root.useTheme ? Qt.alpha(root.tBg, root.bgAlpha) : Qt.alpha(Plasmoid.configuration.bgColor, root.bgAlpha)
        border.width: 1
        border.color: hover.hovered ? Qt.alpha(card.accent, 0.50) : Qt.alpha(card.detailColor, 0.10)
        Behavior on border.color { enabled: root.anim; ColorAnimation { duration: 180 } }
        HoverHandler { id: hover }

        Timer {
            interval: card.updateMs; running: true; repeat: true
            onTriggered: {
                var h = card.history.slice(-root.samplesFor(60, card.updateMs))
                h.push(card.histValue)
                card.history = h
                if (card.dualLines) {
                    var h2 = card.history2.slice(-root.samplesFor(60, card.updateMs))
                    h2.push(card.histValue2)
                    card.history2 = h2
                }
                card.updateAxis()
                if (root.anim) scrollAnim.restart()
                spark.requestPaint()
            }
        }
        function updateAxis() {
            var n = root.samplesFor(Plasmoid.configuration.graphSeconds, card.updateMs)
            var src = dualLines ? history.slice(-n).concat(history2.slice(-n)) : history.slice(-n)
            var h = src.map(function(v) { return Math.min(100, v / histScale * 100) })
            if (h.length === 0) return
            var lo = Math.min.apply(null, h), hi = Math.max.apply(null, h)
            var minSpan = 2
            if (hi - lo < minSpan) { var c = (hi + lo) / 2; lo = c - minSpan / 2; hi = c + minSpan / 2 }
            if (lo < 0) { hi -= lo; lo = 0 }
            if (hi > 100) { lo -= (hi - 100); hi = 100 }
            axisLo = Math.max(0, lo); axisHi = hi
        }
        function fmt(p) {
            if (axisKind === "ram") return root.gib(p / 100 * root.num(ramTotal)) + "G"
            if (axisKind === "net") return root.speed(p / 100 * histScale).replace(" ", "")
            return (axisHi - axisLo < 5 ? p.toFixed(1) : Math.round(p)) + "%"
        }
        onUsageChanged: ring.requestPaint()
        onSChanged: { ring.requestPaint(); spark.requestPaint() }
        onAccentChanged: { ring.requestPaint(); spark.requestPaint() }
        onDetailColorChanged: ring.requestPaint()
        // a new rate means old samples are spaced differently: start the graph fresh
        onUpdateMsChanged: { history = []; history2 = []; spark.requestPaint() }
        onDualLinesChanged: { history = []; history2 = []; spark.requestPaint() }
        onLineColorChanged: spark.requestPaint()
        onLine2ColorChanged: spark.requestPaint()
        Connections { target: Plasmoid.configuration; function onGraphSecondsChanged() { card.updateAxis(); spark.requestPaint() } }
        Connections { target: root; function onFlowLtrChanged() { spark.requestPaint() } }

        RowLayout {
            anchors { fill: parent; margins: 18 * card.s; leftMargin: 18 * card.s }
            spacing: 10 * card.s

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2 * card.s
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5 * card.s
                    IconGlyph {
                        visible: card.showIcon
                        kind: card.iconKind
                        unit: 14 * card.s
                        tint: Qt.alpha(card.titleColor, root.textAlpha)
                    }
                    Text { text: card.title; color: Qt.alpha(card.titleColor, root.textAlpha); font.family: root.fontFamily; font.pixelSize: 13 * card.s * root.fontScale; font.bold: true
                           Layout.fillWidth: true; Layout.minimumWidth: 0
                           fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(7, 9 * card.s)
                           elide: Text.ElideRight }
                    Rectangle {
                        visible: card.temp > 0
                        radius: 8 * card.s
                        color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0.20)
                        implicitWidth: tempText.implicitWidth + 12 * card.s; implicitHeight: 17 * card.s
                        Text { id: tempText; anchors.centerIn: parent
                               text: card.temp.toFixed(0) + " °C"; color: card.accent
                               font.family: root.fontFamily; font.pixelSize: 10 * card.s * root.fontScale; font.bold: true }
                    }
                }
                Text { visible: !card.dual && text !== ""; text: card.detail; color: Qt.alpha(card.detailColor, 0.85 * root.textAlpha); font.family: root.fontFamily; font.pixelSize: 11 * card.s * root.fontScale }
                Text { text: card.extra; color: Qt.alpha(card.detailColor, 0.65 * root.textAlpha); font.family: root.fontFamily; font.pixelSize: 10 * card.s * root.fontScale
                       visible: !card.dual && text !== "" }
                RowLayout {
                    visible: card.dual
                    Layout.fillWidth: true
                    spacing: 10 * card.s
                    Text {
                        text: "\u2193 " + card.downText
                        color: card.dualLines ? Qt.alpha(card.lineColor, root.textAlpha) : Qt.alpha(card.upFaster ? card.detailColor : card.accent, (card.upFaster ? 0.65 : 1.0) * root.textAlpha)
                        font.family: root.fontFamily; font.pixelSize: 11 * card.s * root.fontScale; font.bold: card.dualLines || !card.upFaster
                        Layout.minimumWidth: 0
                    }
                    Text {
                        visible: card.upText !== ""
                        text: "\u2191 " + card.upText
                        color: card.dualLines ? Qt.alpha(card.line2Color, root.textAlpha) : Qt.alpha(card.upFaster ? card.upColor : card.detailColor, (card.upFaster ? 1.0 : 0.65) * root.textAlpha)
                        font.family: root.fontFamily; font.pixelSize: 11 * card.s * root.fontScale; font.bold: card.dualLines || card.upFaster
                        Layout.minimumWidth: 0
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 4 * card.s
                    Item {
                        id: axis
                        visible: card.showAxis
                        Layout.preferredWidth: Math.max(axMax.implicitWidth, axMin.implicitWidth) + 2 * card.s
                        Layout.preferredHeight: 34 * card.s
                        Layout.fillHeight: true
                        Layout.minimumHeight: 34 * card.s
                        Text {
                            id: axMax
                            anchors { top: parent.top; right: parent.right }
                            text: card.fmt(card.axisHi)
                            color: Qt.alpha(card.detailColor, 0.6 * root.textAlpha)
                            font.family: root.fontFamily; font.pixelSize: 9 * card.s * root.fontScale
                        }
                        Text {
                            id: axMin
                            anchors { bottom: parent.bottom; right: parent.right }
                            text: card.fmt(card.axisLo)
                            color: Qt.alpha(card.detailColor, 0.6 * root.textAlpha)
                            font.family: root.fontFamily; font.pixelSize: 9 * card.s * root.fontScale
                        }
                    }
                Canvas {
                    id: spark
                    Layout.fillWidth: true; Layout.preferredHeight: 34 * card.s
                    Layout.fillHeight: true; Layout.minimumHeight: 34 * card.s
                    antialiasing: true
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d"); c.reset()
                        var n = root.samplesFor(Plasmoid.configuration.graphSeconds, card.updateMs)
                        var lo = card.showAxis ? card.axisLo : 0, hi = card.showAxis ? card.axisHi : 100
                        var step = width / (n - 1)
                        var dx = (root.anim ? card.scroll : 0) * step * (root.flowLtr ? -1 : 1)
                        function series(values, color, fillAlpha) {
                            var h = values.slice(-(n + 1)).map(function(v) { return Math.min(100, v / card.histScale * 100) })
                            if (h.length < 2) return
                            var off = (n - h.length) * step, xs = []
                            for (var i = 0; i < h.length; i++) {
                                var x = off + i * step
                                xs.push((root.flowLtr ? width - x : x) + dx)
                            }
                            c.beginPath()
                            for (var j = 0; j < h.length; j++) {
                                var y = height - 2 - ((h[j] - lo) / (hi - lo)) * (height - 4)
                                if (j === 0) c.moveTo(xs[j], y); else c.lineTo(xs[j], y)
                            }
                            c.strokeStyle = color; c.lineWidth = 2 * card.s
                            c.lineJoin = "round"; c.stroke()
                            c.lineTo(xs[h.length - 1], height); c.lineTo(xs[0], height); c.closePath()
                            var g = c.createLinearGradient(0, 0, 0, height)
                            g.addColorStop(0, Qt.alpha(color, fillAlpha))
                            g.addColorStop(1, Qt.alpha(color, 0))
                            c.fillStyle = g; c.fill()
                        }
                        if (card.dualLines) {
                            series(card.history, card.lineColor, 0.22)
                            series(card.history2, card.line2Color, 0.22)
                        } else {
                            series(card.history, card.accent, 0.35)
                        }
                    }
                }
                }
                Item {
                    id: xaxis
                    visible: Plasmoid.configuration.showTimeLabels
                    Layout.leftMargin: card.showAxis ? axis.width + 4 * card.s : 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 14 * card.s

                    Rectangle {
                        width: parent.width; height: 1
                        color: Qt.alpha(card.detailColor, 0.25)
                    }
                    Repeater {
                        model: {
                            var n = Plasmoid.configuration.graphSeconds, a = []
                            for (var t = 0; t <= n; t += 15) a.push(t)
                            return a
                        }
                        delegate: Item {
                            readonly property real frac: modelData / Plasmoid.configuration.graphSeconds
                            readonly property real px: (root.flowLtr ? frac : 1 - frac) * xaxis.width
                            Rectangle {
                                x: Math.max(0, Math.min(xaxis.width - 1, parent.px - 0.5))
                                y: 0; width: 1; height: 3 * card.s
                                color: Qt.alpha(card.detailColor, 0.45)
                            }
                            Text {
                                y: 3 * card.s
                                x: Math.max(0, Math.min(xaxis.width - implicitWidth, parent.px - implicitWidth / 2))
                                text: modelData === 0 ? "now" : modelData + "s"
                                color: Qt.alpha(card.detailColor, 0.6 * root.textAlpha)
                                font.family: root.fontFamily; font.pixelSize: 9 * card.s * root.fontScale
                            }
                        }
                    }
                }
            }

            // Gauge on the right
            Item {
                Layout.preferredWidth: card.gaugeSize; Layout.preferredHeight: card.gaugeSize
                Canvas {
                    id: ring
                    anchors.fill: parent
                    antialiasing: true
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    visible: card.gaugeStyle !== "number"
                    onPaint: {
                        var c = getContext("2d"); c.reset()
                        var st = card.gaugeStyle, kk = card.s * card.k
                        var p = Math.max(0.01, Math.min(1, card.shown / 100))
                        var track = Qt.alpha(card.detailColor, 0.14)
                        var lw = 8 * kk
                        var cx = width / 2, cy = height / 2
                        var r = width / 2 - lw
                        var start = 0.75 * Math.PI, span = 1.5 * Math.PI
                        if (st === "circle") { start = -0.5 * Math.PI; span = 2 * Math.PI }
                        else if (st === "half") { start = Math.PI; span = Math.PI; lw = 10 * kk; r = width / 2 - lw; cy = height / 2 + r / 2 }
                        else if (st === "needle") { lw = 5 * kk }
                        var g = c.createLinearGradient(0, height, width, 0)
                        g.addColorStop(0, Qt.lighter(card.accent, 1.5))
                        g.addColorStop(1, card.accent)
                        c.lineWidth = lw
                        if (st === "segments") {
                            var n = 20, seg = span / n, gap = seg * 0.28
                            c.lineWidth = 9 * kk; c.lineCap = "butt"
                            for (var i = 0; i < n; i++) {
                                var on = ((i + 0.5) / n <= p) || (i === 0 && p > 0.005)
                                c.strokeStyle = on ? g : track
                                c.beginPath()
                                c.arc(cx, cy, r, start + i * seg + gap / 2, start + (i + 1) * seg - gap / 2)
                                c.stroke()
                            }
                            return
                        }
                        c.lineCap = "round"
                        c.strokeStyle = track
                        c.beginPath(); c.arc(cx, cy, r, start, start + span); c.stroke()
                        c.strokeStyle = g
                        c.beginPath(); c.arc(cx, cy, r, start, start + span * p); c.stroke()
                        if (st === "needle") {
                            var ang = start + span * p
                            c.strokeStyle = Qt.alpha(card.detailColor, 0.9)
                            c.lineWidth = 3 * kk
                            c.beginPath()
                            c.moveTo(cx, cy)
                            c.lineTo(cx + Math.cos(ang) * r * 0.78, cy + Math.sin(ang) * r * 0.78)
                            c.stroke()
                            c.fillStyle = card.accent
                            c.beginPath(); c.arc(cx, cy, 4.5 * kk, 0, 2 * Math.PI); c.fill()
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: card.textDy
                    width: parent.width * card.textBoxW
                    height: parent.height * card.textBoxH
                    text: card.centerText
                    color: Qt.alpha(card.titleColor, root.textAlpha)
                    font.family: root.fontFamily; font.pixelSize: 22 * card.s * card.k * card.textScale * root.fontScale
                    font.bold: true
                    fontSizeMode: Text.Fit
                    minimumPixelSize: 8
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    lineHeight: 0.9
                }
            }
        }
    }

    // ---- card order ----
    readonly property var defaultOrder: ["mem", "cpu", "gpu", "net", "disk"]
    readonly property var cardOrder: {
        var saved = Plasmoid.configuration.cardOrder.split(",")
            .filter(function(k) { return defaultOrder.indexOf(k) >= 0 })
        var out = []
        saved.concat(defaultOrder).forEach(function(k) { if (out.indexOf(k) < 0) out.push(k) })
        return out
    }
    function cardShown(k) {
        if (k === "mem") return Plasmoid.configuration.showMemory
        if (k === "cpu") return Plasmoid.configuration.showCpu
        if (k === "gpu") return Plasmoid.configuration.showGpu
        if (k === "net") return Plasmoid.configuration.showNetwork
        return Plasmoid.configuration.showDisk
    }
    function compFor(k) {
        if (k === "mem") return memCard
        if (k === "cpu") return cpuCard
        if (k === "gpu") return gpuCard
        if (k === "net") return netCard
        return diskCard
    }

    Component {
        id: memCard
        StatCard {
            showIcon: Plasmoid.configuration.showIconMemory
            iconKind: "ram"
            updateMs: root.msMem
            showAxis: Plasmoid.configuration.axisMem
            axisKind: "ram"
            title: Plasmoid.configuration.nameMemory
            accent: root.useTheme ? root.tMemC : Plasmoid.configuration.memBarColor
            titleColor: root.useTheme ? root.tText : Plasmoid.configuration.memTitleColor
            detailColor: root.useTheme ? root.tText : Plasmoid.configuration.memDetailColor
            usage: root.ramPct()
            detail: root.gib(root.num(ramUsed)) + " / " + root.gib(root.num(ramTotal)) + " GiB"
        }
    }
    Component {
        id: cpuCard
        StatCard {
            showIcon: Plasmoid.configuration.showIconCpu
            iconKind: "cpu"
            updateMs: root.msCpu
            showAxis: Plasmoid.configuration.axisCpu
            title: Plasmoid.configuration.nameCpu
            accent: root.useTheme ? root.tCpuC : Plasmoid.configuration.cpuBarColor
            titleColor: root.useTheme ? root.tText : Plasmoid.configuration.cpuTitleColor
            detailColor: root.useTheme ? root.tText : Plasmoid.configuration.cpuDetailColor
            usage: root.num(cpuUse)
            temp: cpuTemp.value === undefined ? -1 : root.num(cpuTemp)
        }
    }
    Component {
        id: gpuCard
        StatCard {
            showIcon: Plasmoid.configuration.showIconGpu
            iconKind: "gpu"
            updateMs: root.msGpu
            showAxis: Plasmoid.configuration.axisGpu
            title: Plasmoid.configuration.nameGpu
            accent: root.useTheme ? root.tGpuC : Plasmoid.configuration.gpuBarColor
            titleColor: root.useTheme ? root.tText : Plasmoid.configuration.gpuTitleColor
            detailColor: root.useTheme ? root.tText : Plasmoid.configuration.gpuDetailColor
            usage: root.num(gpuUse)
            temp: gpuTemp.value === undefined ? -1 : root.num(gpuTemp)
            detail: "VRAM " + root.gib(root.num(vramUsed)) + " / " + root.gib(root.num(vramTot)) + " GiB"
        }
    }
    Component {
        id: netCard
        StatCard {
            showIcon: Plasmoid.configuration.showIconNet
            iconKind: "net"
            updateMs: root.msNet
            showAxis: Plasmoid.configuration.axisNet
            axisKind: "net"
            title: Plasmoid.configuration.nameNetwork
            readonly property color netUpC: root.useTheme ? root.tNetUpC : Plasmoid.configuration.netUpColor
            readonly property color netBaseC: root.useTheme ? root.tNetC : Plasmoid.configuration.netBarColor
            accent: root.upActive ? netUpC : netBaseC
            upFaster: root.upActive
            titleColor: root.useTheme ? root.tText : Plasmoid.configuration.netTitleColor
            detailColor: root.useTheme ? root.tText : Plasmoid.configuration.netDetailColor
            usage: root.netPct()
            dualLines: root.netTwo && Plasmoid.configuration.showUpload
            lineColor: netBaseC
            line2Color: netUpC
            histValue: dualLines ? root.num(netDown) : root.netActiveValue()
            histValue2: root.num(netUp)
            histScale: dualLines ? root.netGraphScaleB() : root.netScaleB()
            centerText: (root.upFaster ? "\u2191" : "") + root.speed(root.upFaster ? root.num(netUp) : root.num(netDown)).replace(" ", "\n")
            downText: root.speed(root.num(netDown))
            upText: Plasmoid.configuration.showUpload ? root.speed(root.num(netUp)) : ""
            upColor: netUpC
        }
    }
    Component {
        id: diskCard
        DiskCard {
            title: Plasmoid.configuration.nameDisk
            disks: root.disks
            accent: root.useTheme ? root.tDiskC : Plasmoid.configuration.diskBarColor
            titleColor: root.useTheme ? root.tText : Plasmoid.configuration.diskTitleColor
            detailColor: root.useTheme ? root.tText : Plasmoid.configuration.diskDetailColor
        }
    }

    compactRepresentation: MouseArea {
        id: compact
        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property bool tray: root.inTray
        readonly property real thick: Math.max(16, vertical ? width : height)
        readonly property real px: Math.max(9, Math.round(thick * 0.38 * Plasmoid.configuration.pFontScale / 100))
        readonly property bool ring: tray && Plasmoid.configuration.trayStyle === "ring"
        readonly property bool chips: !tray && root.anyChip
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        onClicked: root.expanded = !root.expanded

        // size of the compact view inside the panel
        readonly property real contentW: ring || (tray) || !chips ? thick : (vertical ? thick : hLayout.implicitWidth + 10)
        readonly property real contentH: ring || (tray) || !chips ? thick : (vertical ? vLayout.implicitHeight + 8 : thick)
        implicitWidth: contentW
        implicitHeight: contentH
        Layout.minimumWidth: vertical ? 0 : contentW
        Layout.preferredWidth: contentW
        Layout.minimumHeight: vertical ? contentH : 0
        Layout.preferredHeight: contentH

        // hover / open highlight
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.min(height / 2, Plasmoid.configuration.cornerRadius * 0.5 + 4)
            color: root.tText
            opacity: root.expanded ? 0.16 : (compact.containsMouse ? 0.10 : 0)
            Behavior on opacity { enabled: root.anim; NumberAnimation { duration: 160 } }
        }

        // ---- system tray: icon or live ring ----
        Item {
            visible: compact.tray
            anchors.fill: parent
            Kirigami.Icon {
                visible: !compact.ring
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height); height: width
                source: "utilities-system-monitor"
                active: compact.containsMouse
            }
            Canvas {
                id: trayRing
                visible: compact.ring
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height) - 2; height: width
                antialiasing: true
                property real v: root.trayPct
                Behavior on v { enabled: root.anim; NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
                readonly property color col: root.loadColor(v) === root.tText ? root.tHighlight : root.loadColor(v)
                onVChanged: requestPaint()
                onColChanged: requestPaint()
                onWidthChanged: requestPaint()
                Connections { target: root; function onTTextChanged() { trayRing.requestPaint() } }
                onPaint: {
                    var c = getContext("2d"); c.reset()
                    if (width <= 0) return
                    var lw = Math.max(2, width * 0.13), r = (width - lw) / 2, cx = width / 2
                    c.lineWidth = lw; c.lineCap = "round"
                    c.strokeStyle = Qt.alpha(root.tText, 0.22)
                    c.beginPath(); c.arc(cx, cx, r, 0, 2 * Math.PI); c.stroke()
                    c.strokeStyle = col
                    c.beginPath(); c.arc(cx, cx, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(100, v) / 100); c.stroke()
                }
                Text {
                    anchors.centerIn: parent
                    text: Math.round(trayRing.v)
                    color: root.tText
                    font.family: root.fontFamily
                    font.bold: true
                    font.pixelSize: Math.max(8, Math.round(parent.width * (text.length > 2 ? 0.34 : 0.42)))
                }
            }
        }

        // ---- panel: only the icon when no chip is chosen ----
        Kirigami.Icon {
            visible: !compact.tray && !compact.chips
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height); height: width
            source: "utilities-system-monitor"
            active: compact.containsMouse
        }

        // ---- panel dials: a small ring gauge per value group; the list is fixed so values just animate ----
        Component {
            id: pillComp
            Item {
                id: pill
                required property string modelData
                readonly property var cd: root.chipData(modelData)
                readonly property bool vert: compact.vertical
                readonly property color vcol: root.loadColor(cd.pct)
                readonly property color accent: vcol === root.tText ? cd.accent : vcol
                readonly property bool isNet: cd.v < 0
                readonly property real dial: vert ? Math.max(18, compact.width - 10) : Math.max(18, compact.thick - 8)
                property real shown: cd.v
                Behavior on shown { enabled: root.anim; NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
                property real fill: cd.pct
                Behavior on fill { enabled: root.anim; NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
                visible: cd.show
                Layout.alignment: Qt.AlignCenter
                Layout.fillWidth: vert
                implicitWidth: vert ? compact.width - 4 : hbody.implicitWidth + 6
                implicitHeight: vert ? vbody.implicitHeight + 6 : compact.thick - 4

                // widest possible text of each part, so the pill never changes width when digits are added
                TextMetrics {
                    id: mVal
                    font.family: root.fontFamily; font.bold: true
                    font.pixelSize: Math.round(compact.px * 1.25)
                    text: "888%"
                }
                TextMetrics {
                    id: mLab
                    font.family: root.fontFamily; font.weight: Font.DemiBold; font.letterSpacing: 0.7
                    font.pixelSize: Math.max(8, Math.round(compact.px * 0.78))
                    text: (Plasmoid.configuration.pLabels ? pill.cd.label : "") + (pill.cd.sub !== "" ? "  " + pill.cd.sub.replace(/\d+/g, "888") : "")
                }
                TextMetrics {
                    id: mNet
                    font.family: root.fontFamily; font.bold: true
                    font.pixelSize: Math.round(compact.px * 1.25)
                    text: "\u2193 888.8 MB/s"
                }

                // ---- horizontal panel: [ring]  big value / small label ----
                RowLayout {
                    id: hbody
                    visible: !pill.vert
                    anchors.centerIn: parent
                    spacing: Math.max(5, Math.round(compact.px * 0.45))
                    Dial {
                        visible: !pill.isNet
                        size: Math.round(compact.thick * 0.56)
                        showNumber: false
                        Layout.alignment: Qt.AlignVCenter
                        fill: pill.fill; accent: pill.accent; vcol: pill.vcol
                    }
                    ColumnLayout {
                        visible: !pill.isNet
                        spacing: 0
                        Layout.preferredWidth: Math.ceil(Math.max(mVal.width, mLab.width + (Plasmoid.configuration.pIcons ? compact.px * 1.4 : 0)))
                        Layout.minimumWidth: Layout.preferredWidth
                        Layout.maximumWidth: Layout.preferredWidth
                        Text {
                            id: valT
                            text: Math.round(pill.shown) + (pill.cd.suf === "\u00b0" ? "\u00b0" : "%")
                            color: pill.vcol
                            font.family: root.fontFamily
                            font.bold: true
                            font.pixelSize: Math.round(compact.px * 1.25)
                            SequentialAnimation on opacity {
                                running: root.anim && Plasmoid.configuration.pPulse && pill.cd.pct >= Plasmoid.configuration.dCrit
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.55; duration: 650; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutSine }
                                onRunningChanged: if (!running) valT.opacity = 1
                            }
                        }
                        RowLayout {
                            spacing: 4
                            visible: Plasmoid.configuration.pLabels || Plasmoid.configuration.pIcons || pill.cd.sub !== ""
                            IconGlyph {
                                visible: Plasmoid.configuration.pIcons
                                kind: pill.cd.kind
                                unit: Math.round(compact.px * 0.9)
                                tint: pill.accent
                            }
                            Text {
                                visible: Plasmoid.configuration.pLabels
                                text: pill.cd.label
                                color: Qt.alpha(root.tText, 0.85)
                                font.family: root.fontFamily
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.7
                                font.pixelSize: Math.max(8, Math.round(compact.px * 0.78))
                            }
                            Text {
                                visible: pill.cd.sub !== ""
                                text: pill.cd.sub
                                color: Qt.alpha(root.tText, 0.85)
                                font.family: root.fontFamily
                                font.pixelSize: Math.max(8, Math.round(compact.px * 0.78))
                            }
                        }
                    }
                    // network has no ring: two clearly coloured lines
                    ColumnLayout {
                        visible: pill.isNet
                        spacing: 0
                        Layout.preferredWidth: Math.ceil(mNet.width)
                        Layout.minimumWidth: Layout.preferredWidth
                        Layout.maximumWidth: Layout.preferredWidth
                        Text {
                            text: pill.cd.txt
                            color: pill.accent
                            font.family: root.fontFamily
                            font.bold: true
                            font.pixelSize: pill.cd.sub !== "" ? Math.round(compact.px * 0.95) : Math.round(compact.px * 1.25)
                        }
                        Text {
                            visible: pill.cd.sub !== ""
                            text: pill.cd.sub
                            color: root.netUpAccent
                            font.family: root.fontFamily
                            font.bold: true
                            font.pixelSize: Math.round(compact.px * 0.95)
                        }
                    }
                }

                // ---- vertical panel: dial over its label ----
                ColumnLayout {
                    id: vbody
                    visible: pill.vert
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 1
                    Dial { visible: !pill.isNet; size: pill.dial; Layout.alignment: Qt.AlignHCenter; fill: pill.fill; shown: pill.shown; accent: pill.accent; vcol: pill.vcol; suffix: pill.cd.suf === "\u00b0" ? "\u00b0" : ""; pulse: Plasmoid.configuration.pPulse && pill.cd.pct >= Plasmoid.configuration.dCrit }
                    Text {
                        visible: pill.isNet
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: pill.cd.txt.replace(/^\S+ /, "")
                        color: pill.accent
                        font.family: root.fontFamily
                        font.bold: true
                        font.pixelSize: Math.max(8, Math.round(compact.width * 0.28))
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 7
                    }
                    Text {
                        visible: Plasmoid.configuration.pLabels
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: pill.cd.label
                        color: Qt.alpha(root.tText, 0.6)
                        font.family: root.fontFamily
                        font.weight: Font.DemiBold
                        font.pixelSize: Math.max(7, Math.round(compact.width * 0.18))
                    }
                }
            }
        }
        RowLayout {
            id: hLayout
            visible: compact.chips && !compact.vertical
            anchors.centerIn: parent
            spacing: Plasmoid.configuration.pSpacing
            Repeater { model: root.panelKeys; delegate: pillComp }
        }
        ColumnLayout {
            id: vLayout
            visible: compact.chips && compact.vertical
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: Plasmoid.configuration.pSpacing / 2
            Repeater { model: root.panelKeys; delegate: pillComp }
        }
    }

    // ---- layout (grid) and drag & drop ----
    property var heights: ({})      // natural height of every card
    property bool settling: false
    function beginSettle() { if (anim) { settling = true; settleTimer.restart() } }
    Connections {
        target: Plasmoid.configuration
        function onShowMemoryChanged() { root.beginSettle() }
        function onShowCpuChanged() { root.beginSettle() }
        function onShowGpuChanged() { root.beginSettle() }
        function onShowNetworkChanged() { root.beginSettle() }
        function onShowDiskChanged() { root.beginSettle() }
        function onCardOrderChanged() { root.beginSettle() }
        function onLayoutModeChanged() { root.beginSettle() }
    }
    Timer { id: settleTimer; interval: 260; onTriggered: root.settling = false }
    property string dragKey: ""
    property real dragX: 0
    property real dragY: 0
    property real grabX: 0
    property real grabY: 0
    property var dragOrder: null
    readonly property var effectiveOrder: dragOrder !== null ? dragOrder : cardOrder.filter(function(k) { return cardShown(k) })
    // size of the widget box, reported by the container (used by the adaptive layout)
    property real boxW: 0
    property real boxH: 0
    // On the desktop every layout mode fills the whole widget box; only the column count differs:
    // adaptive = whatever fits best, vertical = one column, horizontal = one row.
    readonly property bool adaptiveLayout: onDesktop
    readonly property int forcedCols: Plasmoid.configuration.layoutMode === "vertical" ? 1
        : (Plasmoid.configuration.layoutMode === "horizontal" ? Math.max(1, effectiveOrder.length) : 0)
    readonly property real idealW: 320 * s

    // Lay the cards out row by row in c columns of width cw. A row is as tall as its tallest card;
    // spare height (vH) is shared between the rows, and a short last row stretches to the full width.
    function build(order, c, cw, sp, vH) {
        var n = order.length, rows = Math.ceil(n / c), rowNat = [], need = 0, r, i
        for (r = 0; r < rows; r++) {
            var m = 0
            for (i = r * c; i < Math.min(n, (r + 1) * c); i++) m = Math.max(m, heights[order[i]] || 0)
            rowNat.push(m); need += m
        }
        need += Math.max(0, rows - 1) * sp
        var extra = (vH !== null && vH > need && rows > 0) ? (vH - need) / rows : 0
        var cols = Math.min(c, Math.max(1, n))
        var tw = cols * cw + (cols - 1) * sp
        var pos = {}, y = 0
        for (r = 0; r < rows; r++) {
            var rh = rowNat[r] + extra
            var cnt = Math.min(n, (r + 1) * c) - r * c
            var rcw = (tw - (cnt - 1) * sp) / cnt
            for (i = 0; i < cnt; i++) pos[order[r * c + i]] = { x: i * (rcw + sp), y: y, w: rcw, h: rh }
            y += rh + sp
        }
        return { pos: pos, w: tw, h: need + extra * rows, need: need }
    }

    // Adaptive: fit the cards to the widget box. Pick the number of columns whose cards come
    // closest to a nice shape, stretch the cards to fill the box, and zoom out (f < 1) if the
    // box is too small for the cards at their normal size.
    function solveAdaptive(order, W, H) {
        var n = order.length
        var spReal = Plasmoid.configuration.adaptiveSpacing ? Math.max(6, Math.min(20, Math.round(Math.min(W, H) * 0.025))) : Plasmoid.configuration.cardSpacing
        var minCw = idealW * 0.75, idealAspect = 2.25
        var chosen = null, f, vW, vH, sp, c, cw, g, rows
        for (var fi = 0; fi <= 15 && chosen === null; fi++) {
            f = 1 - fi * 0.05
            vW = W / f; vH = H / f; sp = spReal / f
            var bestScore = 1e9, bestC = 0
            for (c = 1; c <= Math.max(1, n); c++) {
                if (forcedCols > 0 && c !== forcedCols) continue
                cw = (vW - (c - 1) * sp) / c
                if (cw < minCw) continue
                g = build(order, c, cw, sp, null)
                if (g.need > vH) continue
                rows = Math.ceil(n / c)
                var score = Math.abs(Math.log(cw / ((vH - (rows - 1) * sp) / rows)) - Math.log(idealAspect))
                if (score < bestScore) { bestScore = score; bestC = c }
            }
            if (bestC > 0) chosen = { f: f, c: bestC, vW: vW, vH: vH, sp: sp }
        }
        if (chosen === null) {
            // too small even zoomed out: use the grid that needs the least height
            f = 0.25; vW = W / f; vH = H / f; sp = spReal / f
            var bestNeed = 1e12, bc = 1
            for (c = 1; c <= Math.max(1, n); c++) {
                if (forcedCols > 0 && c !== forcedCols) continue
                cw = (vW - (c - 1) * sp) / c
                if (cw < minCw) continue
                g = build(order, c, cw, sp, null)
                if (g.need < bestNeed) { bestNeed = g.need; bc = c }
            }
            chosen = { f: f, c: bc, vW: vW, vH: vH, sp: sp }
        }
        cw = (chosen.vW - (chosen.c - 1) * chosen.sp) / chosen.c
        g = build(order, chosen.c, cw, chosen.sp, chosen.vH)
        g.f = chosen.f; g.c = chosen.c; g.cw = cw; g.sp = chosen.sp; g.vH = chosen.vH
        return g
    }

    readonly property var layoutInfo: {
        var order = effectiveOrder
        if (adaptiveLayout && boxW > 0 && boxH > 0) return solveAdaptive(order, boxW - 2 * pad, boxH - 2 * pad)
        var c = Plasmoid.configuration.layoutMode === "horizontal" ? Math.max(1, order.length) : 1
        var sp = Plasmoid.configuration.cardSpacing
        var g = build(order, c, idealW, sp, null)
        g.f = 1; g.c = c; g.cw = idealW; g.sp = sp; g.vH = null
        return g
    }
    function xOf(k) { var p = layoutInfo.pos[k]; return p ? p.x : 0 }
    function yOf(k) { var p = layoutInfo.pos[k]; return p ? p.y : 0 }
    function wOf(k) { var p = layoutInfo.pos[k]; return p ? p.w : idealW }
    function hOf(k) { var p = layoutInfo.pos[k]; return p ? p.h : 0 }

    onSChanged: { dragKey = ""; dragOrder = null }
    function reportHeight(k, h) {
        if (heights[k] !== undefined && Math.abs(heights[k] - h) < 2) return
        var m = Object.assign({}, heights); m[k] = h; heights = m
    }
    function beginDrag(k, mx, my) {
        grabX = mx; grabY = my
        dragOrder = cardOrder.filter(function(x) { return cardShown(x) })
        dragX = xOf(k); dragY = yOf(k)
        dragKey = k
    }
    // cx, cy: pointer position in the card area (before any zoom-out)
    function updateDrag(cx, cy) {
        if (dragKey === "") return
        var info = layoutInfo, me = info.pos[dragKey]
        if (!me) return
        dragX = Math.max(0, Math.min(info.w - me.w, cx - grabX))
        dragY = Math.max(0, Math.min(info.h - me.h, cy - grabY))
        var mx = dragX + me.w / 2, my = dragY + me.h / 2
        var others = dragOrder.filter(function(x) { return x !== dragKey })
        var best = 0, bestD = 1e12
        // try the dragged card in every slot and pick the slot closest to where it is now
        for (var i = 0; i <= others.length; i++) {
            var hyp = others.slice(); hyp.splice(i, 0, dragKey)
            var p = build(hyp, info.c, info.cw, info.sp, info.vH).pos[dragKey]
            var d = Math.pow(p.x + p.w / 2 - mx, 2) + Math.pow(p.y + p.h / 2 - my, 2)
            if (d < bestD) { bestD = d; best = i }
        }
        if (best !== dragOrder.indexOf(dragKey)) {
            var o = others.slice(); o.splice(best, 0, dragKey)
            dragOrder = o
        }
    }
    function endDrag() {
        if (dragKey === "") return
        var full = cardOrder.slice(), vis = dragOrder, vi = 0
        for (var i = 0; i < full.length; i++)
            if (cardShown(full[i])) full[i] = vis[vi++]
        settling = true
        settleTimer.restart()
        dragKey = ""
        dragOrder = null
        Plasmoid.configuration.cardOrder = full.join(",")
    }

    fullRepresentation: Item {
        id: container
        readonly property bool dash: !root.onDesktop
        readonly property real dk: Math.max(0.7, Math.min(1.6, Plasmoid.configuration.dWidth / 400))
        readonly property bool adaptive: !dash && root.adaptiveLayout
        // adaptive: the box is whatever size you drag the widget to; otherwise it hugs the cards
        readonly property real contentW: dash ? Plasmoid.configuration.dWidth : (adaptive ? width : root.layoutInfo.w + 2 * root.pad)
        readonly property real contentH: dash ? (dashLoader.item ? dashLoader.item.implicitHeight : 520 * dk) : (adaptive ? height : root.layoutInfo.h + 2 * root.pad)
        // first size when the widget is added: two columns
        readonly property var initial: root.build(root.effectiveOrder, root.forcedCols > 0 ? root.forcedCols : 2, root.idealW, Plasmoid.configuration.cardSpacing, null)
        implicitWidth: adaptive ? initial.w + 2 * root.pad : contentW
        implicitHeight: adaptive ? initial.h + 2 * root.pad : contentH

        // dropdown opening animation (panel / tray): the cards fade and slide up one after another
        property real openT: 1
        readonly property bool popupAnim: !root.onDesktop && root.anim && Plasmoid.configuration.popupAnim
        Connections {
            target: root
            function onExpandedChanged() { if (container.popupAnim && root.expanded) openAnim.restart() }
        }
        NumberAnimation { id: openAnim; target: container; property: "openT"; from: 0; to: 1; duration: 520; easing.type: Easing.OutCubic }

        Binding { target: root; property: "boxW"; value: container.width }
        Binding { target: root; property: "boxH"; value: container.height }

        // ---- sizing (Vertical / Horizontal layouts) ----
        // Dragging the widget's handles in edit mode changes the Size setting. When something
        // else changes the content size (settings, hiding a card, outer box...), the widget box is
        // locked to the content for a moment so Plasma shrinks/grows it to fit.
        readonly property int nCards: Math.max(1, root.effectiveOrder.length)
        property bool lockSize: true
        readonly property bool fixed: lockSize || !root.onDesktop
        property bool userResizing: false
        property real baseW: 0
        property real baseH: 0
        property int baseScale: 100

        function lock() { lockSize = true; lockTimer.restart() }
        Timer { id: lockTimer; interval: 400; onTriggered: container.lockSize = false }
        Component.onCompleted: { lock(); if (container.popupAnim && root.expanded) openAnim.restart() }

        onContentWChanged: if (!userResizing && !adaptive) lock()
        onContentHChanged: if (!userResizing && !adaptive) lock()

        function sizeEvent() {
            if (adaptive || fixed || width <= 0 || height <= 0) return
            if (!userResizing) {
                baseW = contentW; baseH = contentH
                baseScale = Plasmoid.configuration.scale
                userResizing = true
            }
            tickTimer.restart()
            endTimer.restart()
        }
        onWidthChanged: sizeEvent()
        onHeightChanged: sizeEvent()
        Timer {
            id: tickTimer
            interval: 50
            onTriggered: {
                if (!container.userResizing || container.baseW <= 0 || container.baseH <= 0) return
                var rw = container.width / container.baseW
                var rh = container.height / container.baseH
                var r = Math.abs(rw - 1) >= Math.abs(rh - 1) ? rw : rh
                var pct = Math.round(container.baseScale * r / 5) * 5
                pct = Math.max(50, Math.min(250, pct))
                if (pct !== Plasmoid.configuration.scale) Plasmoid.configuration.scale = pct
            }
        }
        Timer {
            id: endTimer
            interval: 450
            onTriggered: { container.userResizing = false; container.lock() }
        }

        Layout.minimumWidth: adaptive ? 160 : (fixed ? contentW : 320 * 0.5 + 2 * root.pad)
        Layout.preferredWidth: implicitWidth
        Layout.maximumWidth: adaptive ? 100000 : (fixed ? contentW : 320 * 2.5 + 2 * root.pad)
        Layout.minimumHeight: adaptive ? 120 : (fixed ? contentH : 40)
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: adaptive ? 100000 : (fixed ? contentH : 5000)

        Loader {
            id: dashLoader
            active: container.dash
            anchors.fill: parent
            sourceComponent: Dashboard {
                rt: root
                k: container.dk
                openT: container.openT
                animate: root.anim
            }
        }

        Rectangle {
            x: 0; y: 0
            width: container.contentW
            height: container.contentH
            visible: root.outerBox && !container.dash
            radius: Math.min(Plasmoid.configuration.cornerRadius + root.pad * 0.5, height / 2)
            color: root.useTheme ? Qt.alpha(root.tBg, Plasmoid.configuration.outerOpacity / 100) : Qt.alpha(Plasmoid.configuration.bgColor, Plasmoid.configuration.outerOpacity / 100)
            border.width: 1
            border.color: Qt.alpha(root.tText, 0.10)
        }

        // the cards live in a "virtual" area that is zoomed out when the widget is very small
        Item {
            id: content
            visible: !container.dash
            x: root.pad; y: root.pad
            width: root.layoutInfo.w
            height: root.layoutInfo.h
            scale: root.layoutInfo.f
            transformOrigin: Item.TopLeft

            Repeater {
                model: root.defaultOrder
                delegate: Loader {
                    id: slot
                    required property int index
                    required property var modelData
                    readonly property bool dragged: root.dragKey === modelData
                    width: root.wOf(modelData)
                    height: root.hOf(modelData)
                    visible: root.cardShown(modelData)
                    sourceComponent: root.compFor(modelData)
                    x: dragged ? root.dragX : root.xOf(modelData)
                    y: dragged ? root.dragY : root.yOf(modelData)
                    z: dragged ? 100 : 0
                    scale: dragged ? 1.03 : 1.0
                    readonly property real stag: container.popupAnim ? Math.max(0, Math.min(1, container.openT * (container.nCards + 1) - index)) : 1
                    opacity: (dragged ? 0.92 : 1.0) * stag
                    transform: Translate { y: (1 - slot.stag) * 14 }
                    transformOrigin: Item.Center
                    Behavior on x { enabled: root.anim && !slot.dragged && (root.dragKey !== "" || root.settling); NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: root.anim && !slot.dragged && (root.dragKey !== "" || root.settling); NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on scale { enabled: root.anim; NumberAnimation { duration: 120 } }
                    // cards report their natural height; the layout decides how tall they really are
                    Connections {
                        target: slot.item
                        ignoreUnknownSignals: true
                        function onImplicitHeightChanged() { if (slot.item) root.reportHeight(modelData, slot.item.implicitHeight) }
                    }
                    NumberAnimation { id: fadeIn; property: "opacity"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
                    function playFade() { if (root.anim && item) { fadeIn.target = item; fadeIn.restart() } }
                    onLoaded: { root.reportHeight(modelData, item.implicitHeight); playFade() }
                    onVisibleChanged: if (visible) playFade()

                    MouseArea {
                        anchors.fill: parent
                        z: 10
                        pressAndHoldInterval: 350
                        cursorShape: slot.dragged ? Qt.ClosedHandCursor : Qt.ArrowCursor
                        onPressAndHold: function(mouse) { root.beginDrag(modelData, mouse.x, mouse.y) }
                        onPositionChanged: function(mouse) {
                            if (slot.dragged) {
                                var pt = mapToItem(content, mouse.x, mouse.y)
                                root.updateDrag(pt.x, pt.y)
                            }
                        }
                        onReleased: root.endDrag()
                        onCanceled: root.endDrag()
                    }
                }
            }
        }
    }
}
