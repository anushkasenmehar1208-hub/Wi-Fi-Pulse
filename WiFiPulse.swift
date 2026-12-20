import AppKit
import CoreWLAN
import Darwin

struct Counters {
    let down: UInt32
    let up: UInt32
}

func counters(for name: String) -> Counters? {
    var list: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&list) == 0, let first = list else { return nil }
    defer { freeifaddrs(first) }
    var node: UnsafeMutablePointer<ifaddrs>? = first
    while let current = node {
        let entry = current.pointee
        if let address = entry.ifa_addr, address.pointee.sa_family == UInt8(AF_LINK), String(cString: entry.ifa_name) == name, let data = entry.ifa_data {
            let stats = data.assumingMemoryBound(to: if_data.self).pointee
            return Counters(down: UInt32(truncatingIfNeeded: stats.ifi_ibytes), up: UInt32(truncatingIfNeeded: stats.ifi_obytes))
        }
        node = entry.ifa_next
    }
    return nil
}

final class Pulse: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    var timer: Timer?
    var previous: (name: String, counts: Counters, time: TimeInterval)?
    var down = 0.0
    var up = 0.0
    var interfaceName = ""
    var available = false
    var unit = UserDefaults.standard.object(forKey: "unit") == nil ? 1 : UserDefaults.standard.integer(forKey: "unit")
    var mode = UserDefaults.standard.integer(forKey: "mode")
    var info: NSMenuItem!
    var units: [NSMenuItem] = []
    var modes: [NSMenuItem] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        menu.delegate = self
        let heading = NSMenuItem(title: "Wi-Fi Pulse", action: nil, keyEquivalent: "")
        heading.isEnabled = false
        menu.addItem(heading)
        info = NSMenuItem(title: "Starting…", action: nil, keyEquivalent: "")
        info.isEnabled = false
        menu.addItem(info)
        let note = NSMenuItem(title: "Live traffic, not a speed test", action: nil, keyEquivalent: "")
        note.isEnabled = false
        menu.addItem(note)
        menu.addItem(.separator())
        for (index, label) in ["Bits per second", "Bytes per second (KB/s or MB/s)"].enumerated() {
            let choice = NSMenuItem(title: label, action: #selector(setUnit(_:)), keyEquivalent: "")
            choice.target = self
            choice.tag = index
            menu.addItem(choice)
            units.append(choice)
        }
        menu.addItem(.separator())
        for (index, label) in ["Show both", "Download only", "Upload only"].enumerated() {
            let choice = NSMenuItem(title: label, action: #selector(setMode(_:)), keyEquivalent: "")
            choice.target = self
            choice.tag = index
            menu.addItem(choice)
            modes.append(choice)
        }
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Wi-Fi Pulse", action: #selector(quitApp(_:)), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        status.menu = menu
        sample()
        timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in self?.sample() }
        RunLoop.main.add(timer!, forMode: .common)
    }

    func menuWillOpen(_ menu: NSMenu) {
        info.title = available ? "Wi-Fi (\(interfaceName))  ↓ \(format(down))  ↑ \(format(up))" : "Wi-Fi unavailable"
        for choice in units { choice.state = choice.tag == unit ? .on : .off }
        for choice in modes { choice.state = choice.tag == mode ? .on : .off }
    }

    @objc func setUnit(_ sender: NSMenuItem) {
        unit = sender.tag
        UserDefaults.standard.set(unit, forKey: "unit")
        render()
    }
    @objc func setMode(_ sender: NSMenuItem) {
        mode = sender.tag
        UserDefaults.standard.set(mode, forKey: "mode")
        render()
    }
    @objc func quitApp(_ sender: NSMenuItem) { NSApplication.shared.terminate(nil) }

    func sample() {
        guard let wifi = CWWiFiClient.shared().interface(), let name = wifi.interfaceName, wifi.powerOn(), let current = counters(for: name) else {
            available = false
            previous = nil
            down = 0
            up = 0
            render()
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        if let old = previous, old.name == name, now > old.time, now - old.time < 5 {
            let elapsed = now - old.time
            let received = Double(current.down &- old.counts.down) / elapsed
            let sent = Double(current.up &- old.counts.up) / elapsed
            down = received < 1_500_000_000 ? received : 0
            up = sent < 1_500_000_000 ? sent : 0
        } else {
            down = 0
            up = 0
        }
        previous = (name, current, now)
        interfaceName = name
        available = true
        render()
    }

    func format(_ bytesPerSecond: Double) -> String {
        if unit != 0 { return bytesPerSecond >= 1_000_000 ? String(format: "%.2fMB/s", bytesPerSecond / 1_000_000) : String(format: "%.1fKB/s", bytesPerSecond / 1_000) }
        var value = unit == 0 ? bytesPerSecond * 8 : bytesPerSecond
        let suffixes = unit == 0 ? ["b/s", "kb/s", "Mb/s", "Gb/s"] : ["B/s", "KB/s", "MB/s", "GB/s"]
        var index = 0
        while value >= 1000 && index < suffixes.count - 1 {
            value /= 1000
            index += 1
        }
        let number = String(format: value >= 100 ? "%.0f" : "%.1f", value)
        return number + suffixes[index]
    }

    func render() {
        let label: String
        if !available { label = "Wi-Fi —" }
        else if mode == 1 { label = "↓ " + format(down) }
        else if mode == 2 { label = "↑ " + format(up) }
        else { label = "↓ " + format(down) + "  ↑ " + format(up) }
        status.button?.attributedTitle = NSAttributedString(string: label, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)])
        status.button?.toolTip = "Wi-Fi Pulse — live upload and download traffic"
    }
}

let app = NSApplication.shared
let delegate = Pulse()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
