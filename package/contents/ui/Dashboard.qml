import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.ksysguard.sensors as Sensors

// Dropdown shown when the widget sits in a panel or the system tray.
Item {
    id: dash
    required property var rt
    property real k: 1
    property real openT: 1
    property bool animate: true
    // which card is opened for details: "", cpu, ram, gpu, vram, disk, net
    property string sel: ""
    property string hoverKey: ""
    function toggle(k) { sel = (sel === k ? "" : k) }

    readonly property real m: 12 * k
    implicitWidth: 400 * k
    implicitHeight: col.implicitHeight + 2 * m

    readonly property color txt: rt.tText
    readonly property string ff: rt.fontFamily
    function stag(i) { return animate ? Math.max(0, Math.min(1, openT * 6 - i)) : 1 }
    function lvl(p) { return p >= critAt ? "#f87171" : (p >= warnAt ? "#fbbf24" : "#4ade80") }
    function tlvl(t) { return t >= 85 ? "#f87171" : (t >= 70 ? "#fbbf24" : "#4ade80") }
    function ringCol(p, acc) { return p >= critAt ? "#f87171" : (p >= warnAt ? "#fbbf24" : acc) }

    // ---- live values ----
    readonly property real cpu: rt.vCpu
    readonly property real ram: rt.ramPct()
    readonly property real gpu: rt.vGpu
    readonly property real cpuT: rt.vCpuT
    readonly property real gpuT: rt.vGpuT
    readonly property real vram: rt.vVram
    readonly property real disk: rt.disks.length > 0 ? rt.disks[0].pct : -1
    readonly property real down: rt.vDown
    readonly property real up: rt.vUp
    readonly property real gs: Math.max(1, rt.netGraphScaleB())
    readonly property color aCpu: rt.chipData("cpu").accent
    readonly property color aRam: rt.chipData("ram").accent
    readonly property color aGpu: rt.chipData("gpu").accent
    readonly property color aNet: rt.chipData("net").accent
    readonly property color aUp: rt.netUpAccent

    // network card: expands while there is traffic and shrinks 8 s after it goes quiet
    property bool netActive: false
    readonly property real netBusy: down + up
    onNetBusyChanged: if (netBusy > 100 * 1024) { netActive = true; netIdle.restart() }
    Timer { id: netIdle; interval: 8000; onTriggered: dash.netActive = dash.netBusy > 100 * 1024 }

    // ---- user options (Panel & tray page) ----
    readonly property real warnAt: Plasmoid.configuration.dWarn
    readonly property real critAt: Plasmoid.configuration.dCrit
    readonly property real cardRadius: Plasmoid.configuration.dRadius
    readonly property real tintF: Plasmoid.configuration.dOpacity / 100
    readonly property bool showDetail: Plasmoid.configuration.dDetail

    // ---- the three headline metrics (shared by every hero style) ----
    readonly property string heroStyle: heroStyles.indexOf(rt.heroStyle) >= 0 ? rt.heroStyle : "tanks"
    readonly property var heroItems: [ { k: "cpu", t: "CPU" }, { k: "ram", t: "RAM" }, { k: "gpu", t: "GPU" } ]
    function valOf(k) { return k === "cpu" ? cpu : (k === "ram" ? ram : gpu) }
    function accOf(k) { return k === "cpu" ? aCpu : (k === "ram" ? aRam : aGpu) }
    function detailOf(k, multi) {
        if (!showDetail) return ""
        if (k === "cpu") return cpuT >= 0 ? Math.round(cpuT) + "\u00b0C" : ""
        if (k === "ram") return multi ? rt.gib(rt.vRamUsed) + " GiB used\nof " + rt.gib(rt.vRamTotal) + " GiB" : rt.gib(rt.vRamUsed) + " / " + rt.gib(rt.vRamTotal) + " GiB"
        return gpuT >= 0 ? Math.round(gpuT) + "\u00b0C" : ""
    }
    readonly property var heroStyles: ["tanks", "gauges", "bars"]
    function nextStyle() {
        var i = heroStyles.indexOf(heroStyle)
        rt.setHeroStyle(heroStyles[(i + 1) % heroStyles.length])
    }

    // ---- detail data (read from /proc and /sys by code/details.sh only while a card is open) ----
    property var kv: ({})
    property var ioPrev: ({})
    property real ioR: -1
    property real ioW: -1
    onSelChanged: { kv = {}; ioPrev = ({}); ioR = -1; ioW = -1 }
    readonly property string script: String(Qt.resolvedUrl("../code/details.sh")).replace(/^file:\/\//, "")
    P5Support.DataSource {
        engine: "executable"
        interval: 2000
        connectedSources: dash.sel !== "" ? ["sh '" + dash.script + "' " + dash.sel] : []
        onNewData: function(source, data) {
            var o = {}, io = {}, ts = 0, models = {}, nv = []
            String(data["stdout"] || "").split("\n").forEach(function(l) {
                var i = l.indexOf("=")
                if (l.indexOf("io:") === 0) { var p = l.split(":"); io[p[1]] = Number(p[2]); io[p[1] + "#w"] = Number(p[3]) }
                else if (l.indexOf("model:") === 0) { var q = l.split(":"); models[q[1]] = q.slice(2).join(":") }
                else if (i > 0) {
                    var key = l.substring(0, i), val = l.substring(i + 1)
                    if (key === "nvmetemp") nv.push(Number(val) / 1000)
                    else o[key] = val
                }
            })
            o.nvme = nv; o.models = models
            if (o.ts) ts = Number(o.ts)
            // disk throughput from the change in sectors read / written
            if (ts > 0) {
                var prev = dash.ioPrev
                if (prev.ts && ts > prev.ts) {
                    var r = 0, w = 0
                    for (var dev in io) {
                        if (dev.indexOf("#w") >= 0) continue
                        r += (io[dev] - (prev.io[dev] || 0)) * 512
                        w += (io[dev + "#w"] - (prev.io[dev + "#w"] || 0)) * 512
                    }
                    var dt = ts - prev.ts
                    dash.ioR = Math.max(0, r / dt); dash.ioW = Math.max(0, w / dt)
                }
                dash.ioPrev = { ts: ts, io: io }
            }
            dash.kv = o
        }
    }
    function n(key) { var v = kv[key]; return v === undefined || v === "" ? NaN : Number(v) }
    function mhz(v) { return isNaN(v) ? "\u2014" : (v >= 1000 ? (v / 1000).toFixed(2) + " GHz" : Math.round(v) + " MHz") }
    function gb(b) { return isNaN(b) ? "\u2014" : rt.gib(b) + " GiB" }
    function rate(b) { return b < 0 ? "\u2014" : rt.speed(b) }
    function dur(s) {
        if (isNaN(s)) return "\u2014"
        var d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
        return (d > 0 ? d + "d " : "") + h + "h " + m + "m"
    }
    function tc(v) { return isNaN(v) || v <= 0 ? "" : Math.round(v / 1000) + "\u00b0" }
    // rows of the detail card: l = label, v = value, p = bar (0-100, -1 for none), w = spans both columns
    function buildRows() {
        var r = [], s = sel
        function add(l, v, p, w) { r.push({ l: l, v: v, p: p === undefined ? -1 : p, w: !!w }) }
        if (s === "cpu") {
            add("Usage", Math.round(cpu) + "%", cpu)
            add("Temperature", cpuT >= 0 ? Math.round(cpuT) + "\u00b0C" : "\u2014", cpuT >= 0 ? cpuT : -1)
            var cap = n("mhz_cap")
            add("Clock (average)", mhz(n("mhz_avg")), isNaN(cap) || isNaN(n("mhz_avg")) ? -1 : n("mhz_avg") / cap * 100)
            add("Clock (fastest core)", mhz(n("mhz_top")) + (isNaN(cap) ? "" : "  /  " + mhz(cap)))
            add("Load average", kv.load || "\u2014")
            add("Tasks (running / total)", kv.procs || "\u2014")
            add("Governor", kv.gov || "\u2014")
            add("Uptime", dur(n("uptime")))
        } else if (s === "ram") {
            var t = rt.vRamTotal, u = rt.vRamUsed
            add("Used", gb(u) + " / " + gb(t), ram, true)
            add("Available", gb(n("avail")))
            add("Free", gb(n("free")))
            add("Cached", gb(n("cached")))
            add("Buffers", gb(n("buffers")))
            add("Shared", gb(n("shmem")))
        } else if (s === "gpu") {
            add("Usage", Math.round(gpu) + "%", gpu)
            var tl = []
            if (!isNaN(n("temp1_input"))) tl.push(tc(n("temp1_input")) + " edge")
            if (!isNaN(n("temp2_input"))) tl.push(tc(n("temp2_input")) + " junction")
            if (!isNaN(n("temp3_input"))) tl.push(tc(n("temp3_input")) + " memory")
            add("Temperature", tl.length ? tl.join("  \u00b7  ") : (gpuT >= 0 ? Math.round(gpuT) + "\u00b0C" : "\u2014"), gpuT >= 0 ? gpuT : -1)
            var pw = !isNaN(n("power1_average")) ? n("power1_average") : n("power1_input"), cp = n("power1_cap")
            add("Power", isNaN(pw) ? "\u2014" : (pw / 1e6).toFixed(0) + " W" + (isNaN(cp) ? "" : " / " + (cp / 1e6).toFixed(0) + " W"), isNaN(pw) || isNaN(cp) ? -1 : pw / cp * 100)
            var sc = !isNaN(n("sclk")) ? n("sclk") : n("freq1_input") / 1e6
            add("Core clock", mhz(sc))
            var mc = !isNaN(n("mclk")) ? n("mclk") : n("freq2_input") / 1e6
            add("Memory clock", mhz(mc))
            add("Fan", isNaN(n("fan1_input")) ? "\u2014" : n("fan1_input") + " RPM")
            add("Video memory", gb(n("mem_info_vram_used")) + " / " + gb(n("mem_info_vram_total")), vram)
        } else if (s === "vram") {
            add("Used", gb(n("mem_info_vram_used")) + " / " + gb(n("mem_info_vram_total")), vram, true)
            add("Visible VRAM", gb(n("mem_info_vis_vram_used")) + " / " + gb(n("mem_info_vis_vram_total")))
            add("System memory (GTT)", gb(n("mem_info_gtt_used")) + " / " + gb(n("mem_info_gtt_total")))
            add("Memory clock", mhz(!isNaN(n("mclk")) ? n("mclk") : n("freq2_input") / 1e6))
            add("Memory activity", isNaN(n("mem_busy_percent")) ? "\u2014" : n("mem_busy_percent") + "%", isNaN(n("mem_busy_percent")) ? -1 : n("mem_busy_percent"))
            add("Memory temperature", isNaN(n("temp3_input")) ? "\u2014" : tc(n("temp3_input")) + "C")
        } else if (s === "disk") {
            add("Read", rate(ioR))
            add("Write", rate(ioW))
            var nv = kv.nvme || []
            for (var i = 0; i < nv.length; i++) add(nv.length > 1 ? "NVMe " + (i + 1) + " temperature" : "NVMe temperature", Math.round(nv[i]) + "\u00b0C", nv[i])
            var md = kv.models || {}
            for (var dv in md) add(dv, md[dv], -1, true)
        } else if (s === "net") {
            add("Download", rt.speed(down), down / gs * 100)
            add("Upload", rt.speed(up), up / gs * 100)
            var pd = 0, pu = 0
            for (var a = 0; a < rt.hDown.length; a++) pd = Math.max(pd, rt.hDown[a])
            for (var b = 0; b < rt.hUp.length; b++) pu = Math.max(pu, rt.hUp[b])
            add("Peak download (90 s)", rt.speed(pd))
            add("Peak upload (90 s)", rt.speed(pu))
            add("Interface", (kv.iface || "\u2014") + (kv.wifi === "1" ? "  (Wi-Fi)" : ""))
            add("Address", kv.ip || "\u2014")
            add("Link speed", isNaN(n("linkspeed")) ? "\u2014" : n("linkspeed") + " Mbit/s")
            add("Total received / sent", gb(n("rx")) + " / " + gb(n("tx")))
        }
        return r
    }
    readonly property var rows: buildRows()
    readonly property string detTitle: ({ cpu: "CPU", ram: "Memory", gpu: "GPU", vram: "Video memory", disk: "Disks", net: "Network" })[sel] || ""
    readonly property string detSub: sel === "cpu" ? (kv.model || "") : (sel === "gpu" || sel === "vram" ? (kv.name || "") : "")

    // plain text whose colour can follow `base` (name kept from an earlier version that flashed)
    component FlashText: Text {
        property color flash: dash.txt
        property color base: dash.txt
        color: base
    }

    component HeroHit: MouseArea {
        property string k: ""
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: dash.hoverKey = containsMouse ? k : (dash.hoverKey === k ? "" : dash.hoverKey)
        onClicked: dash.toggle(k)
    }

    component Card: Rectangle {
        id: cardRoot
        property int si: 0
        property string key: ""          // card opened when this one is clicked
        property color hi: dash.aCpu
        readonly property bool selected: key !== "" && dash.sel === key
        readonly property bool hot: hit.containsMouse
        radius: dash.cardRadius * dash.k
        color: Qt.alpha(dash.txt, Math.min(0.9, (selected ? 0.15 : (hot ? 0.11 : 0.07)) * dash.tintF))
        border.width: 1
        border.color: selected ? Qt.alpha(hi, 0.7) : Qt.alpha(dash.txt, hot ? 0.2 : 0.10)
        opacity: dash.stag(si)
        transform: Translate { y: (1 - dash.stag(si)) * 14 * dash.k }
        Behavior on color { enabled: dash.animate; ColorAnimation { duration: 140 } }
        Behavior on border.color { enabled: dash.animate; ColorAnimation { duration: 140 } }
        MouseArea {
            id: hit
            anchors.fill: parent
            enabled: cardRoot.key !== ""
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: dash.toggle(cardRoot.key)
        }
    }

    ColumnLayout {
        id: col
        x: dash.m; y: dash.m
        width: dash.width - 2 * dash.m
        spacing: 10 * dash.k

        // ================= hero: three rings + big numbers =================
        Card {
            id: hero
            si: 0
            visible: Plasmoid.configuration.dShowHero
            Layout.fillWidth: true
            Layout.preferredHeight: (dash.heroStyle === "gauges" ? 148 : (dash.heroStyle === "tanks" ? 138 : 150)) * dash.k
            Behavior on Layout.preferredHeight { enabled: dash.animate; NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
            border.color: Qt.alpha(dash.aCpu, 0.4)
            HoverHandler { id: heroHover }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(dash.aCpu, 0.30) }
                GradientStop { position: 1.0; color: Qt.alpha(dash.aGpu, 0.08) }
            }

            // ================= style 2: gauges =================
            Item {
                id: gaugesView
                anchors.fill: parent
                opacity: dash.heroStyle === "gauges" ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { enabled: dash.animate; NumberAnimation { duration: 250 } }
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8 * dash.k
                    spacing: 0
                    Repeater {
                        model: dash.heroItems
                        delegate: Item {
                            id: gcol
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredWidth: 1
                            readonly property real v: dash.valOf(modelData.k)
                            readonly property color ac: dash.accOf(modelData.k)
                            readonly property bool on: dash.sel === modelData.k || dash.hoverKey === modelData.k
                            property real shown: v
                            Behavior on shown { enabled: dash.animate; NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                            Rectangle {
                                anchors.fill: parent; anchors.margins: 2 * dash.k
                                radius: 12 * dash.k
                                color: Qt.alpha(gcol.ac, gcol.on ? 0.16 : 0)
                                Behavior on color { enabled: dash.animate; ColorAnimation { duration: 150 } }
                            }
                            Text {
                                anchors.top: parent.top; anchors.topMargin: 8 * dash.k; anchors.horizontalCenter: parent.horizontalCenter
                                text: gcol.modelData.t
                                color: Qt.alpha(dash.txt, 0.7)
                                font.family: dash.ff; font.weight: Font.DemiBold; font.letterSpacing: 1
                                font.pixelSize: Math.round(12 * dash.k)
                            }
                            Canvas {
                                id: gg
                                width: Math.min(parent.width - 14 * dash.k, 112 * dash.k); height: width / 2 + 8 * dash.k
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 26 * dash.k
                                antialiasing: true
                                property real f: gcol.shown
                                property color col: dash.ringCol(gcol.v, gcol.ac)
                                onFChanged: requestPaint()
                                onColChanged: requestPaint()
                                onWidthChanged: requestPaint()
                                Connections { target: dash; function onTxtChanged() { gg.requestPaint() } }
                                onPaint: {
                                    var g = getContext("2d"); g.reset()
                                    if (width <= 0) return
                                    var lw = 8 * dash.k, cx = width / 2, cy = height - 6 * dash.k, r = cx - lw
                                    g.lineCap = "round"
                                    g.lineWidth = lw; g.strokeStyle = Qt.alpha(dash.txt, 0.12)
                                    g.beginPath(); g.arc(cx, cy, r, Math.PI, 2 * Math.PI); g.stroke()
                                    // tick marks
                                    g.lineWidth = 1; g.strokeStyle = Qt.alpha(dash.txt, 0.3)
                                    for (var i = 0; i <= 10; i++) {
                                        var an = Math.PI + Math.PI * i / 10, r1 = r - lw * 0.9, r2 = r - lw * (i % 5 === 0 ? 1.9 : 1.4)
                                        g.beginPath(); g.moveTo(cx + r1 * Math.cos(an), cy + r1 * Math.sin(an)); g.lineTo(cx + r2 * Math.cos(an), cy + r2 * Math.sin(an)); g.stroke()
                                    }
                                    var v = Math.max(0, Math.min(100, f)) / 100
                                    if (v > 0.004) {
                                        g.lineWidth = lw; g.strokeStyle = col
                                        g.beginPath(); g.arc(cx, cy, r, Math.PI, Math.PI + Math.PI * v); g.stroke()
                                    }
                                    // needle
                                    var na = Math.PI + Math.PI * v, nl = r - lw * 2.1
                                    g.lineWidth = 2.2 * dash.k; g.strokeStyle = dash.txt
                                    g.beginPath(); g.moveTo(cx, cy); g.lineTo(cx + nl * Math.cos(na), cy + nl * Math.sin(na)); g.stroke()
                                    g.fillStyle = dash.txt
                                    g.beginPath(); g.arc(cx, cy, 3.5 * dash.k, 0, 2 * Math.PI); g.fill()
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 26 * dash.k + gg.height + 2 * dash.k
                                text: Math.round(gcol.shown) + "%"
                                color: dash.txt
                                font.family: dash.ff; font.bold: true
                                font.pixelSize: Math.round(22 * dash.k)
                            }
                            Text {
                                anchors.bottom: parent.bottom; anchors.bottomMargin: 6 * dash.k; anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - 10 * dash.k
                                horizontalAlignment: Text.AlignHCenter
                                text: dash.detailOf(gcol.modelData.k, false)
                                color: Qt.alpha(dash.txt, 0.65)
                                font.family: dash.ff
                                font.pixelSize: Math.round(11 * dash.k)
                                fontSizeMode: Text.HorizontalFit
                                minimumPixelSize: 8
                            }
                            HeroHit { k: gcol.modelData.k }
                        }
                    }
                }
            }

            // ================= style 3: liquid tanks =================
            Item {
                id: tanksView
                anchors.fill: parent
                opacity: dash.heroStyle === "tanks" ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { enabled: dash.animate; NumberAnimation { duration: 250 } }
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8 * dash.k
                    spacing: 0
                    Repeater {
                        model: dash.heroItems
                        delegate: Item {
                            id: tcol
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredWidth: 1
                            readonly property real v: dash.valOf(modelData.k)
                            readonly property color ac: dash.accOf(modelData.k)
                            readonly property bool on: dash.sel === modelData.k || dash.hoverKey === modelData.k
                            property real shown: v
                            Behavior on shown { enabled: dash.animate; NumberAnimation { duration: 800; easing.type: Easing.OutCubic } }
                            Rectangle {
                                anchors.fill: parent; anchors.margins: 2 * dash.k
                                radius: 12 * dash.k
                                color: Qt.alpha(tcol.ac, tcol.on ? 0.16 : 0)
                                Behavior on color { enabled: dash.animate; ColorAnimation { duration: 150 } }
                            }
                            Canvas {
                                id: tank
                                width: 36 * dash.k; height: parent.height - 18 * dash.k
                                anchors.left: parent.left; anchors.leftMargin: 12 * dash.k
                                anchors.verticalCenter: parent.verticalCenter
                                antialiasing: true
                                property real phase: 0
                                property real f: tcol.shown
                                property color col: dash.ringCol(tcol.v, tcol.ac)
                                NumberAnimation on phase { running: dash.animate && Plasmoid.configuration.dWaves && tanksView.visible; from: 0; to: 2 * Math.PI; duration: 2400; loops: Animation.Infinite }
                                onPhaseChanged: requestPaint()
                                onFChanged: requestPaint()
                                onColChanged: requestPaint()
                                Connections { target: dash; function onTxtChanged() { tank.requestPaint() } }
                                onPaint: {
                                    var g = getContext("2d"); g.reset()
                                    if (width <= 0 || height <= 0) return
                                    var w = width, h = height, rad = 12 * dash.k
                                    var lvl = Math.max(0, Math.min(100, f)) / 100
                                    g.save()
                                    g.beginPath(); g.roundedRect(1, 1, w - 2, h - 2, rad, rad); g.clip()
                                    g.fillStyle = Qt.alpha(dash.txt, 0.06); g.fillRect(0, 0, w, h)
                                    if (lvl > 0.005) {
                                        var top = h - 3 - (h - 6) * lvl, amp = Math.min(3.2 * dash.k, (h - top) * 0.5)
                                        var wave = function(off, a, alpha) {
                                            g.beginPath(); g.moveTo(0, h)
                                            for (var x = 0; x <= w; x += 2) g.lineTo(x, top + a * Math.sin(phase + off + x / w * 5.2))
                                            g.lineTo(w, h); g.closePath()
                                            var gr = g.createLinearGradient(0, top, 0, h)
                                            gr.addColorStop(0, Qt.alpha(col, alpha)); gr.addColorStop(1, Qt.alpha(col, alpha * 0.55))
                                            g.fillStyle = gr; g.fill()
                                        }
                                        wave(1.7, amp, 0.45)
                                        wave(0, amp, 0.95)
                                    }
                                    g.restore()
                                    g.lineWidth = 1.5; g.strokeStyle = Qt.alpha(dash.txt, 0.35)
                                    g.beginPath(); g.roundedRect(1, 1, w - 2, h - 2, rad, rad); g.stroke()
                                    // level marks
                                    g.lineWidth = 1; g.strokeStyle = Qt.alpha(dash.txt, 0.25)
                                    for (var m = 1; m <= 3; m++) {
                                        var y = h * m / 4
                                        g.beginPath(); g.moveTo(w - 7 * dash.k, y); g.lineTo(w - 2, y); g.stroke()
                                    }
                                }
                            }
                            Column {
                                anchors.left: tank.right; anchors.leftMargin: 9 * dash.k
                                anchors.right: parent.right; anchors.rightMargin: 4 * dash.k
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2 * dash.k
                                Text {
                                    text: tcol.modelData.t
                                    color: Qt.alpha(dash.txt, 0.7)
                                    font.family: dash.ff; font.weight: Font.DemiBold; font.letterSpacing: 1
                                    font.pixelSize: Math.round(12 * dash.k)
                                }
                                Text {
                                    text: Math.round(tcol.shown) + "%"
                                    color: dash.txt
                                    font.family: dash.ff; font.bold: true
                                    font.pixelSize: Math.round(24 * dash.k)
                                }
                                Text {
                                    width: parent.width
                                    text: dash.detailOf(tcol.modelData.k, true)
                                    color: Qt.alpha(dash.txt, 0.7)
                                    font.family: dash.ff
                                    font.pixelSize: Math.round(11 * dash.k)
                                    fontSizeMode: Text.HorizontalFit
                                    minimumPixelSize: 8
                                }
                            }
                            HeroHit { k: tcol.modelData.k }
                        }
                    }
                }
            }

            // ================= style 4: neon segment bars =================
            Item {
                id: barsView
                anchors.fill: parent
                opacity: dash.heroStyle === "bars" ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { enabled: dash.animate; NumberAnimation { duration: 250 } }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10 * dash.k
                    spacing: 4 * dash.k
                    Repeater {
                        model: dash.heroItems
                        delegate: Item {
                            id: brow
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            readonly property real v: dash.valOf(modelData.k)
                            readonly property color ac: dash.accOf(modelData.k)
                            readonly property bool on: dash.sel === modelData.k || dash.hoverKey === modelData.k
                            readonly property int segs: 30
                            property real shown: v
                            Behavior on shown { enabled: dash.animate; NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                            Rectangle {
                                anchors.fill: parent
                                radius: 10 * dash.k
                                color: Qt.alpha(brow.ac, brow.on ? 0.16 : 0)
                                Behavior on color { enabled: dash.animate; ColorAnimation { duration: 150 } }
                            }
                            Text {
                                id: bl
                                anchors.left: parent.left; anchors.leftMargin: 8 * dash.k
                                anchors.verticalCenter: parent.verticalCenter
                                width: 34 * dash.k
                                text: brow.modelData.t
                                color: Qt.alpha(dash.txt, 0.7)
                                font.family: dash.ff; font.weight: Font.DemiBold; font.letterSpacing: 1
                                font.pixelSize: Math.round(12 * dash.k)
                            }
                            Text {
                                id: bv
                                anchors.right: parent.right; anchors.rightMargin: 8 * dash.k
                                anchors.verticalCenter: parent.verticalCenter
                                width: 58 * dash.k
                                horizontalAlignment: Text.AlignRight
                                text: Math.round(brow.shown) + "%"
                                color: dash.txt
                                font.family: dash.ff; font.bold: true
                                font.pixelSize: Math.round(22 * dash.k)
                            }
                            Column {
                                anchors.left: bl.right; anchors.leftMargin: 6 * dash.k
                                anchors.right: bv.left; anchors.rightMargin: 8 * dash.k
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3 * dash.k
                                Row {
                                    id: segRow
                                    width: parent.width
                                    spacing: 2 * dash.k
                                    Repeater {
                                        model: brow.segs
                                        delegate: Rectangle {
                                            required property int index
                                            width: (segRow.width - (brow.segs - 1) * 2 * dash.k) / brow.segs
                                            height: 11 * dash.k
                                            radius: 2 * dash.k
                                            readonly property bool lit: index < Math.round(brow.shown / 100 * brow.segs)
                                            color: lit ? dash.ringCol(index / brow.segs * 100, brow.ac) : Qt.alpha(dash.txt, 0.10)
                                            Behavior on color { enabled: dash.animate; ColorAnimation { duration: 180 } }
                                        }
                                    }
                                }
                                Text {
                                    width: parent.width
                                    visible: text !== ""
                                    text: dash.detailOf(brow.modelData.k, false)
                                    color: Qt.alpha(dash.txt, 0.7)
                                    font.family: dash.ff
                                    font.pixelSize: Math.round(11 * dash.k)
                                    fontSizeMode: Text.HorizontalFit
                                    minimumPixelSize: 8
                                }
                            }
                            HeroHit { k: brow.modelData.k }
                        }
                    }
                }
            }

            // ================= switch style =================
            Rectangle {
                id: styleBtn
                anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: 6 * dash.k
                width: 24 * dash.k; height: 24 * dash.k; radius: width / 2
                z: 20
                opacity: heroHover.hovered ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { enabled: dash.animate; NumberAnimation { duration: 150 } }
                color: Qt.alpha(dash.txt, sbMa.containsMouse ? 0.28 : 0.14)
                Text { anchors.centerIn: parent; text: "\u25a6"; color: dash.txt; font.pixelSize: Math.round(12 * dash.k) }
                MouseArea { id: sbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dash.nextStyle() }
            }
        }

        // ================= two tiles: video memory and disk (click for details) =================
        RowLayout {
            Layout.fillWidth: true
            spacing: 8 * dash.k
            visible: Plasmoid.configuration.dShowVram || Plasmoid.configuration.dShowDisk
            Repeater {
                model: [ { k: "vr", t: "Video memory", s: "vram" }, { k: "dk", t: "Disk", s: "disk" } ]
                delegate: Card {
                    id: tile
                    required property var modelData
                    si: 1
                    visible: modelData.k === "vr" ? Plasmoid.configuration.dShowVram : Plasmoid.configuration.dShowDisk
                    key: modelData.s
                    hi: modelData.k === "vr" ? dash.aGpu : dash.aRam
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 64 * dash.k
                    readonly property bool isVr: modelData.k === "vr"
                    readonly property real v: isVr ? dash.vram : dash.disk
                    readonly property string sub: !dash.showDetail ? "" : isVr
                        ? (dash.vram < 0 ? "" : dash.rt.gib(dash.rt.vVramUsed) + " / " + dash.rt.gib(dash.rt.vVramTotal) + " GiB")
                        : (dash.rt.disks.length > 0 ? dash.rt.diskSize(dash.rt.disks[0].used) + " / " + dash.rt.diskSize(dash.rt.disks[0].total) : "")
                    Text {
                        x: 12 * dash.k; y: 9 * dash.k
                        text: tile.modelData.t
                        color: Qt.alpha(dash.txt, 0.7)
                        font.family: dash.ff; font.weight: Font.DemiBold
                        font.pixelSize: Math.round(12 * dash.k)
                    }
                    FlashText {
                        id: tv
                        x: 12 * dash.k; y: 25 * dash.k
                        text: tile.v < 0 ? "\u2014" : Math.round(tile.v) + "%"
                        base: tile.v < 0 ? Qt.alpha(dash.txt, 0.5) : dash.lvl(tile.v)
                        flash: dash.txt
                        font.family: dash.ff; font.bold: true
                        font.pixelSize: Math.round(22 * dash.k)
                    }
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 12 * dash.k
                        anchors.baseline: tv.baseline
                        text: tile.sub
                        color: Qt.alpha(dash.txt, 0.7)
                        font.family: dash.ff
                        font.pixelSize: Math.round(11 * dash.k)
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 12 * dash.k; rightMargin: 12 * dash.k; bottomMargin: 8 * dash.k }
                        height: 4 * dash.k; radius: height / 2
                        color: Qt.alpha(dash.txt, 0.12)
                        Rectangle {
                            width: Math.max(parent.height, parent.width * Math.max(0, Math.min(100, tile.v)) / 100)
                            height: parent.height; radius: height / 2
                            color: dash.lvl(tile.v)
                            Behavior on width { enabled: dash.animate; NumberAnimation { duration: 300; easing.type: Easing.OutQuad } }
                        }
                    }
                }
            }
        }

        // ================= network: slim strip when idle, half-arc when there is traffic =================
        Card {
            id: netCard
            si: 2
            visible: Plasmoid.configuration.dShowNet
            key: "net"
            hi: dash.aNet
            Layout.fillWidth: true
            Layout.preferredHeight: dash.netActive ? 118 * dash.k : 56 * dash.k
            Behavior on Layout.preferredHeight { enabled: dash.animate; NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
            clip: true

            // ---- idle: speeds on both sides, a quiet 60 s history line in between ----
            Item {
                id: idleGroup
                anchors.fill: parent
                opacity: dash.netActive ? 0 : 1
                visible: opacity > 0.01
                Behavior on opacity { enabled: dash.animate; NumberAnimation { duration: 250 } }
                Column {
                    anchors.left: parent.left; anchors.leftMargin: 14 * dash.k
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1 * dash.k
                    Text { text: "\u2193 Download"; color: Qt.alpha(dash.txt, 0.7); font.family: dash.ff; font.weight: Font.DemiBold; font.pixelSize: Math.round(11 * dash.k) }
                    Text { text: dash.rt.speed(dash.down); color: dash.txt; font.family: dash.ff; font.bold: true; font.pixelSize: Math.round(17 * dash.k) }
                }
                Column {
                    anchors.right: parent.right; anchors.rightMargin: 14 * dash.k
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1 * dash.k
                    Text { anchors.right: parent.right; text: "Upload \u2191"; color: Qt.alpha(dash.txt, 0.7); font.family: dash.ff; font.weight: Font.DemiBold; font.pixelSize: Math.round(11 * dash.k) }
                    Text { anchors.right: parent.right; text: dash.rt.speed(dash.up); color: dash.aUp; font.family: dash.ff; font.bold: true; font.pixelSize: Math.round(17 * dash.k) }
                }
                Canvas {
                    id: strip
                    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: parent.bottom; leftMargin: 120 * dash.k; rightMargin: 120 * dash.k; topMargin: 14 * dash.k; bottomMargin: 10 * dash.k }
                    antialiasing: true
                    property var sd: dash.rt.hDown
                    property var su: dash.rt.hUp
                    onSdChanged: requestPaint()
                    onSuChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    Connections { target: dash; function onTxtChanged() { strip.requestPaint() } }
                    onPaint: {
                        var g = getContext("2d"); g.reset()
                        if (width <= 0 || height <= 0) return
                        var N = 60, w = width, h = height, ymax = 262144
                        for (var i = 0; i < sd.length; i++) ymax = Math.max(ymax, sd[i])
                        for (var j = 0; j < su.length; j++) ymax = Math.max(ymax, su[j])
                        g.lineWidth = 1; g.strokeStyle = Qt.alpha(dash.txt, 0.14)
                        g.beginPath(); g.moveTo(0, h - 0.5); g.lineTo(w, h - 0.5); g.stroke()
                        function line(arr, col) {
                            if (!arr || arr.length < 2) return
                            var a = arr.slice(-N), step = w / (N - 1), x0 = w - (a.length - 1) * step
                            g.beginPath()
                            for (var i = 0; i < a.length; i++) {
                                var x = x0 + i * step, y = h - 1 - Math.min(1, a[i] / ymax) * (h - 3)
                                if (i === 0) g.moveTo(x, y); else g.lineTo(x, y)
                            }
                            g.lineWidth = 1.6 * dash.k; g.lineJoin = "round"; g.strokeStyle = col; g.stroke()
                        }
                        line(sd, dash.aNet)
                        line(su, dash.aUp)
                    }
                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -4 * dash.k
                        text: "Network idle"
                        visible: dash.rt.hDown.length > 0 && !dash.netActive
                        color: Qt.alpha(dash.txt, 0.45)
                        font.family: dash.ff
                        font.pixelSize: Math.round(11 * dash.k)
                    }
                }
            }

            // ---- active: the half-arc ----
            Item {
                id: arcGroup
                anchors.fill: parent
                opacity: dash.netActive ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { enabled: dash.animate; NumberAnimation { duration: 250 } }
                Canvas {
                    id: arc
                    width: 190 * dash.k; height: 100 * dash.k
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 12 * dash.k
                    antialiasing: true
                    property real d: Math.min(1, dash.down / dash.gs)
                    property real u: Math.min(1, dash.up / dash.gs)
                    Behavior on d { enabled: dash.animate; NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                    Behavior on u { enabled: dash.animate; NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                    onDChanged: requestPaint()
                    onUChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    Connections { target: dash; function onTxtChanged() { arc.requestPaint() } }
                    onPaint: {
                        var g = getContext("2d"); g.reset()
                        if (width <= 0) return
                        var lw = 7 * dash.k, cx = width / 2, cy = height - 2 * dash.k, r = cx - lw
                        g.lineCap = "round"
                        // baseline
                        g.lineWidth = 1; g.strokeStyle = Qt.alpha(dash.txt, 0.18)
                        g.beginPath(); g.moveTo(0, cy); g.lineTo(width, cy); g.stroke()
                        function half(rad, v, col, w) {
                            g.lineWidth = w
                            g.strokeStyle = Qt.alpha(dash.txt, 0.10)
                            g.beginPath(); g.arc(cx, cy, rad, Math.PI, 2 * Math.PI); g.stroke()
                            if (v <= 0.004) return
                            g.strokeStyle = col
                            g.beginPath(); g.arc(cx, cy, rad, Math.PI, Math.PI + Math.PI * v); g.stroke()
                        }
                        half(r, d, dash.aNet, lw)
                        half(r - lw - 4 * dash.k, u, dash.aUp, lw * 0.6)
                        // knob at the end of the download arc
                        var ang = Math.PI + Math.PI * d
                        var kx = cx + r * Math.cos(ang), ky = cy + r * Math.sin(ang)
                        g.fillStyle = Qt.alpha(dash.aNet, 0.25)
                        g.beginPath(); g.arc(kx, ky, lw * 1.7, 0, 2 * Math.PI); g.fill()
                        g.fillStyle = dash.aNet
                        g.beginPath(); g.arc(kx, ky, lw * 0.9, 0, 2 * Math.PI); g.fill()
                    }
                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 6 * dash.k
                        spacing: 0
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Network"
                            color: Qt.alpha(dash.txt, 0.7)
                            font.family: dash.ff; font.weight: Font.DemiBold
                            font.pixelSize: Math.round(12 * dash.k)
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dash.rt.speed(dash.down + dash.up)
                            color: dash.aNet
                            font.family: dash.ff; font.bold: true
                            font.pixelSize: Math.round(16 * dash.k)
                        }
                    }
                }
                Column {
                    anchors.left: parent.left; anchors.leftMargin: 14 * dash.k
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 8 * dash.k
                    spacing: 2 * dash.k
                    Text { text: "↓ Download"; color: Qt.alpha(dash.txt, 0.7); font.family: dash.ff; font.weight: Font.DemiBold; font.pixelSize: Math.round(12 * dash.k) }
                    FlashText { text: dash.rt.speed(dash.down); flash: dash.aNet; font.family: dash.ff; font.bold: true; font.pixelSize: Math.round(19 * dash.k) }
                }
                Column {
                    anchors.right: parent.right; anchors.rightMargin: 14 * dash.k
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 8 * dash.k
                    spacing: 2 * dash.k
                    Text { anchors.right: parent.right; text: "Upload ↑"; color: Qt.alpha(dash.txt, 0.7); font.family: dash.ff; font.weight: Font.DemiBold; font.pixelSize: Math.round(12 * dash.k) }
                    FlashText { anchors.right: parent.right; text: dash.rt.speed(dash.up); base: dash.aUp; flash: dash.txt; transformOrigin: Item.Right; font.family: dash.ff; font.bold: true; font.pixelSize: Math.round(19 * dash.k) }
                }
            }
        }

        // ================= details (opens when a card above is clicked) =================
        Card {
            id: det
            si: 3
            readonly property bool open: dash.sel !== ""
            readonly property real want: open ? detCol.implicitHeight + 24 * dash.k : 0
            Layout.fillWidth: true
            Layout.preferredHeight: want
            Behavior on Layout.preferredHeight { enabled: dash.animate; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            visible: open || height > 1
            clip: true
            hi: dash.aCpu

            readonly property color c1: dash.sel === "cpu" ? dash.aCpu : (dash.sel === "ram" ? dash.aRam : (dash.sel === "net" ? dash.aNet : dash.aGpu))
            Column {
                id: detCol
                x: 12 * dash.k; y: 12 * dash.k
                width: parent.width - 24 * dash.k
                spacing: 10 * dash.k

                // header: title, model, close
                RowLayout {
                    width: parent.width
                    spacing: 8 * dash.k
                    Text {
                        text: dash.detTitle
                        color: dash.txt
                        font.family: dash.ff; font.bold: true
                        font.pixelSize: Math.round(15 * dash.k)
                    }
                    Text {
                        Layout.fillWidth: true
                        text: dash.detSub
                        elide: Text.ElideRight
                        color: Qt.alpha(dash.txt, 0.6)
                        font.family: dash.ff
                        font.pixelSize: Math.round(11 * dash.k)
                    }
                    Rectangle {
                        Layout.preferredWidth: 22 * dash.k; Layout.preferredHeight: 22 * dash.k
                        radius: width / 2
                        color: Qt.alpha(dash.txt, closeMa.containsMouse ? 0.18 : 0.08)
                        Text { anchors.centerIn: parent; text: "\u2715"; color: dash.txt; font.pixelSize: Math.round(10 * dash.k) }
                        MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dash.sel = "" }
                    }
                }

                // CPU: one small bar per thread
                Item {
                    id: coresBox
                    visible: dash.sel === "cpu" && coreCount > 0
                    readonly property int coreCount: Math.min(32, Math.round(dash.n("threads") || 0))
                    width: parent.width
                    height: visible ? 46 * dash.k : 0
                    Row {
                        anchors.fill: parent
                        spacing: 3 * dash.k
                        Repeater {
                            model: dash.sel === "cpu" ? coresBox.coreCount : 0
                            delegate: Item {
                                id: core
                                required property int index
                                width: (coresBox.width - (coresBox.coreCount - 1) * 3 * dash.k) / coresBox.coreCount
                                height: coresBox.height
                                Sensors.Sensor { id: cs; sensorId: "cpu/cpu" + core.index + "/usage" }
                                readonly property real val: Math.max(0, Math.min(100, Number(cs.value) || 0))
                                Rectangle {
                                    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: coreLbl.top; bottomMargin: 2 * dash.k }
                                    radius: 4 * dash.k
                                    color: Qt.alpha(dash.txt, 0.08)
                                    Rectangle {
                                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                        height: Math.max(2 * dash.k, parent.height * core.val / 100)
                                        Behavior on height { enabled: dash.animate; NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                                        radius: parent.radius
                                        color: dash.ringCol(core.val, dash.aCpu)
                                    }
                                }
                                Text {
                                    id: coreLbl
                                    anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                                    text: core.index
                                    color: Qt.alpha(dash.txt, 0.5)
                                    font.family: dash.ff
                                    font.pixelSize: Math.round(8 * dash.k)
                                }
                            }
                        }
                    }
                }

                // Disks: one bar per mounted disk
                Column {
                    visible: dash.sel === "disk"
                    width: parent.width
                    spacing: 6 * dash.k
                    Repeater {
                        model: dash.sel === "disk" ? dash.rt.disks : []
                        delegate: Item {
                            id: dsk
                            required property var modelData
                            width: parent.width
                            height: 30 * dash.k
                            Text {
                                anchors.left: parent.left; anchors.top: parent.top
                                text: dsk.modelData.name
                                color: dash.txt
                                font.family: dash.ff; font.bold: true
                                font.pixelSize: Math.round(12 * dash.k)
                            }
                            Text {
                                anchors.right: parent.right; anchors.top: parent.top
                                text: dash.rt.diskSize(dsk.modelData.used) + " / " + dash.rt.diskSize(dsk.modelData.total) + "  \u00b7  " + Math.round(dsk.modelData.pct) + "%"
                                color: Qt.alpha(dash.txt, 0.75)
                                font.family: dash.ff
                                font.pixelSize: Math.round(11 * dash.k)
                            }
                            Rectangle {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                height: 6 * dash.k; radius: height / 2
                                color: Qt.alpha(dash.txt, 0.12)
                                Rectangle {
                                    width: Math.max(parent.height, parent.width * Math.min(100, dsk.modelData.pct) / 100)
                                    height: parent.height; radius: height / 2
                                    color: dash.ringCol(dsk.modelData.pct, dash.aRam)
                                    Behavior on width { enabled: dash.animate; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                                }
                            }
                        }
                    }
                }

                // key / value facts
                GridLayout {
                    width: parent.width
                    columns: 2
                    columnSpacing: 14 * dash.k
                    rowSpacing: 9 * dash.k
                    Repeater {
                        model: dash.rows.length
                        delegate: Item {
                            id: kvRow
                            required property int index
                            readonly property var modelData: dash.rows[index] || ({ l: "", v: "", p: -1, w: false })
                            Layout.columnSpan: modelData.w ? 2 : 1
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: kvCol.implicitHeight
                            Column {
                                id: kvCol
                                width: parent.width
                                spacing: 2 * dash.k
                                Text {
                                    text: kvRow.modelData.l
                                    color: Qt.alpha(dash.txt, 0.6)
                                    font.family: dash.ff
                                    font.pixelSize: Math.round(11 * dash.k)
                                }
                                FlashText {
                                    width: parent.width
                                    text: kvRow.modelData.v
                                    elide: Text.ElideRight
                                    flash: det.c1
                                    font.family: dash.ff; font.bold: true
                                    font.pixelSize: Math.round(13 * dash.k)
                                }
                                Rectangle {
                                    visible: kvRow.modelData.p >= 0
                                    width: parent.width; height: 4 * dash.k; radius: height / 2
                                    color: Qt.alpha(dash.txt, 0.12)
                                    Rectangle {
                                        width: Math.max(parent.height, parent.width * Math.min(100, kvRow.modelData.p) / 100)
                                        height: parent.height; radius: height / 2
                                        color: dash.ringCol(kvRow.modelData.p, det.c1)
                                        Behavior on width { enabled: dash.animate; NumberAnimation { duration: 400; easing.type: Easing.OutQuad } }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ================= footer =================
        RowLayout {
            visible: Plasmoid.configuration.dShowFooter
            Layout.fillWidth: true
            opacity: dash.stag(4)
            Rectangle {
                Layout.preferredWidth: 7 * dash.k; Layout.preferredHeight: 7 * dash.k
                radius: width / 2; color: "#4ade80"
                SequentialAnimation on opacity {
                    running: dash.animate; loops: Animation.Infinite
                    NumberAnimation { to: 0.3; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                }
            }
            Text { text: dash.sel === "" ? "Live  \u00b7  tap a card for details" : "Live"; color: Qt.alpha(dash.txt, 0.6); font.family: dash.ff; font.pixelSize: Math.round(11 * dash.k) }
            Item { Layout.fillWidth: true }
            Text { text: "System Monitor"; color: Qt.alpha(dash.txt, 0.6); font.family: dash.ff; font.bold: true; font.pixelSize: Math.round(11 * dash.k) }
        }
    }
}
