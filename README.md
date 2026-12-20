# Wi-Fi Pulse

Wi-Fi Pulse is a small macOS menu-bar app that shows live download and upload traffic on your Wi-Fi interface. It samples about once per second. It is a traffic monitor, not an internet speed test.

## Download and install

Download Wi-Fi-Pulse-0.1.0.zip from the Assets section of [Releases](https://github.com/anushkasenmehar1208-hub/Wi-Fi-Pulse/releases). Unzip it, move Wi-Fi Pulse.app to Applications, then open it. The app appears in the menu bar rather than the Dock.

This early build targets macOS 13 or later and contains Apple silicon and Intel slices. It has been tested on one Apple silicon Mac running macOS 27; Intel Macs and older macOS versions have not yet been tested.

The download is ad-hoc signed, not signed with an Apple Developer ID or notarized. macOS may block it because the developer cannot be verified. Review the source and build it yourself if you prefer. If you decide to trust the download, macOS offers a per-app Open Anyway option in Privacy & Security; do not disable Gatekeeper globally.

## Use

The down arrow shows download traffic and the up arrow shows upload traffic. Click the numbers to choose bits or bytes per second, and show both directions or just one. Byte mode uses decimal units: 1 KB = 1,000 bytes and 1 MB = 1,000,000 bytes. Below 1 MB/s it shows KB/s; at or above that it shows MB/s.

Choose Quit Wi-Fi Pulse from the menu to stop it. It does not start automatically at login; reopen it after restarting. If Wi-Fi is off or unavailable, the menu bar shows Wi-Fi --. Ethernet and other interfaces are not shown.

## How it works and limitations

The app reads local Wi-Fi interface byte counters and saves the menu choices locally. The source contains no telemetry or network-upload code. Values reflect traffic over the interface, including local network traffic, not the maximum speed of your connection. Brief resets or very high rates may affect the readings; the high-rate MB/s branch has not been stress-tested.

## Build from source

With Xcode Command Line Tools installed, download WiFiPulse.swift and Info.plist from this repository into the same folder. In Terminal, change to that folder and run:

```sh
mkdir -p "Wi-Fi Pulse.app/Contents/MacOS"
cp Info.plist "Wi-Fi Pulse.app/Contents/Info.plist"
swiftc WiFiPulse.swift -o "Wi-Fi Pulse.app/Contents/MacOS/WiFiPulse" -framework AppKit -framework CoreWLAN
codesign --force --sign - "Wi-Fi Pulse.app"
open "Wi-Fi Pulse.app"
```

This builds for the current Mac and uses an ad-hoc signature. No separate source-code license has been specified yet.
