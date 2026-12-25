import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("General")
        icon: "preferences-system-performance"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Appearance")
        icon: "preferences-desktop-theme"
        source: "configAppearance.qml"
    }
    ConfigCategory {
        name: i18n("Panel & tray")
        icon: "view-list-icons"
        source: "configPanel.qml"
    }
    ConfigCategory {
        name: i18n("Memory")
        icon: "media-flash"
        source: "configMemory.qml"
    }
    ConfigCategory {
        name: i18n("CPU")
        icon: "cpu"
        source: "configCpu.qml"
    }
    ConfigCategory {
        name: i18n("GPU")
        icon: "video-display"
        source: "configGpu.qml"
    }
    ConfigCategory {
        name: i18n("Network")
        icon: "network-wired"
        source: "configNetwork.qml"
    }
    ConfigCategory {
        name: i18n("Disks")
        icon: "drive-harddisk"
        source: "configDisks.qml"
    }
}
