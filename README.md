# System Monitor Bars

A KDE Plasma 6 widget that shows memory, CPU, GPU, network and disks as cards, on the desktop, in the panel or in the system tray.

<img src="screenshots/SystemMonitorBars.png" alt="SystemMonitorBars screenshot" width="360">

## Features

- Cards with animated gauges in several styles, plus a network graph
- Choose which values the panel shows, including temperatures and video memory
- Popup with an overview and more detail on each part of the system
- Live ring in the system tray for CPU, memory, GPU or whichever is highest
- Colors from your Plasma theme or color scheme, or your own
- Warning colors when usage gets high
- Adjustable update rate, layout, sizes and animations

It only reads system information. It doesn't need administrator rights and doesn't go online.

## Requirements

- KDE Plasma 6 with KSystemStats (package `ksystemstats` on Arch), which Plasma normally installs
- `lspci` (package `pciutils`) to show the graphics card's name

The basic GPU values come from Plasma and use the first graphics card. The extra GPU details in the popup, such as clock speeds, power and fan speed, are read from the AMD driver (`amdgpu`), so they stay empty on other cards.

## Install

```sh
git clone https://github.com/NulaDev/SystemMonitorBars.git
cd SystemMonitorBars
kpackagetool6 --type Plasma/Applet --install package
```

Then right-click your panel or desktop, choose **Add or Manage Widgets…**, and search for **System Monitor Bars**.

To update, run `git pull`, then the same command with `--upgrade` instead of `--install`, and log out and back in.

To remove it:

```sh
kpackagetool6 --type Plasma/Applet --remove org.user.systemmonitorbars
```

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
