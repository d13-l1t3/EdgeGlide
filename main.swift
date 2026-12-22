import AppKit
import ApplicationServices
import ServiceManagement

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let speeds = [("Медленно", 500.0), ("Средне", 900.0), ("Быстро", 1500.0)]
    let edges = [("Узкая (4 мм)", 4.0), ("Средняя (7 мм)", 7.0), ("Широкая (11 мм)", 11.0)]
    let defaults = UserDefaults.standard
    var item: NSStatusItem!
    weak var loginItem: NSMenuItem?
    var trackers: [UnsafeMutableRawPointer: Tracker] = [:]

    var glideDevice: UnsafeMutableRawPointer?
    var dir = Vec(x: 0, y: 0)
    var pos = CGPoint.zero
    var began = 0.0, lastTick = 0.0, lastFrame = 0.0
    var timer: Timer?

    var now: Double { ProcessInfo.processInfo.systemUptime }

    func applicationDidFinishLaunching(_ n: Notification) {
        defaults.register(defaults: ["enabled": true, "speed": 900.0, "edge": 7.0])
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "cursorarrow.motionlines", accessibilityDescription: "EdgeGlide")
        rebuildMenu()

        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)

        Trackpads.shared.onFrame = { [weak self] in self?.frame($0, $1) }
        connect()
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self?.connect() }
        }
    }

    @objc func connect() {
        stop()
        Trackpads.shared.start()
        trackers = Trackpads.shared.sizes.mapValues { Tracker(width: $0.w, height: $0.h) }
        applyEdge()
    }
    func applyEdge() { trackers.values.forEach { $0.edge = defaults.double(forKey: "edge") } }

    // MARK: доводка

    func frame(_ device: UnsafeMutableRawPointer, _ raw: [RawTouch]) {
        guard let tr = trackers[device] else { return }
        let touches = raw.map { Touch(id: $0.id, pos: Vec(x: $0.x * tr.width, y: $0.y * tr.height)) }
        let v = tr.frame(t: now, touches: touches, button: leftDown)
        if device == glideDevice { lastFrame = now }
        if let v, defaults.bool(forKey: "enabled") {
            dir = v
            if glideDevice == nil { begin(device) }
        } else if device == glideDevice { stop() }
    }

    var leftDown: Bool { CGEventSource.buttonState(.combinedSessionState, button: .left) }

    func begin(_ device: UnsafeMutableRawPointer) {
        guard AXIsProcessTrusted(), let p = CGEvent(source: nil)?.location else { return }
        glideDevice = device
        pos = p
        began = now; lastTick = now; lastFrame = now
        let t = Timer(timeInterval: 1.0 / 120, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop() { timer?.invalidate(); timer = nil; glideDevice = nil }

    func tick() {
        let t = now
        // Если тачпад замолчал, курсор не должен уехать сам по себе.
        if t - lastFrame > 0.3 { stop(); return }
        let ramp = min(1, (t - began) / 0.6)
        let step = defaults.double(forKey: "speed") * (0.3 + 0.7 * ramp) * (t - lastTick)
        lastTick = t
        let next = clamp(CGPoint(x: pos.x + dir.x * step, y: pos.y - dir.y * step))
        let dx = next.x.rounded() - pos.x.rounded(), dy = next.y.rounded() - pos.y.rounded()
        pos = next
        if dx == 0 && dy == 0 { return }
        let e = CGEvent(mouseEventSource: nil, mouseType: leftDown ? .leftMouseDragged : .mouseMoved,
                        mouseCursorPosition: pos, mouseButton: .left)
        e?.setIntegerValueField(.mouseEventDeltaX, value: Int64(dx))
        e?.setIntegerValueField(.mouseEventDeltaY, value: Int64(dy))
        e?.post(tap: .cghidEventTap)
    }

    /// Не выпускает курсор за экраны, но даёт скользить вдоль границы.
    func clamp(_ p: CGPoint) -> CGPoint {
        for c in [p, CGPoint(x: p.x, y: pos.y), CGPoint(x: pos.x, y: p.y)] {
            var n: UInt32 = 0
            if CGGetDisplaysWithPoint(c, 0, nil, &n) == .success, n > 0 { return c }
        }
        return pos
    }

    // MARK: меню

    func rebuildMenu() {
        let m = NSMenu()
        add(m, "Доводить при нажатии у края", #selector(toggle), on: defaults.bool(forKey: "enabled"))
        m.addItem(.separator())
        submenu(m, "Скорость", speeds, "speed", #selector(setSpeed))
        submenu(m, "Полоса у края", edges, "edge", #selector(setEdge))
        m.addItem(.separator())
        loginItem = add(m, "Запускать при входе", #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        add(m, "Переподключить тачпад", #selector(connect))
        add(m, "Выйти", #selector(quit))
        m.delegate = self
        item.menu = m
    }
    /// Автозапуск можно выключить и в системных настройках, поэтому сверяемся при каждом открытии.
    func menuWillOpen(_ menu: NSMenu) {
        loginItem?.state = switch SMAppService.mainApp.status {
        case .enabled: .on
        case .requiresApproval: .mixed
        default: .off
        }
    }
    @discardableResult
    func add(_ m: NSMenu, _ title: String, _ action: Selector, on: Bool = false) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: "")
        i.target = self; i.state = on ? .on : .off
        m.addItem(i)
        return i
    }
    func submenu(_ m: NSMenu, _ title: String, _ options: [(String, Double)], _ key: String, _ action: Selector) {
        let sub = NSMenu()
        for (name, value) in options {
            add(sub, name, action, on: defaults.double(forKey: key) == value).representedObject = value
        }
        let i = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        i.submenu = sub
        m.addItem(i)
    }
    @objc func toggle() { defaults.set(!defaults.bool(forKey: "enabled"), forKey: "enabled"); stop(); rebuildMenu() }
    @objc func setSpeed(_ i: NSMenuItem) { defaults.set(i.representedObject, forKey: "speed"); rebuildMenu() }
    @objc func setEdge(_ i: NSMenuItem) { defaults.set(i.representedObject, forKey: "edge"); applyEdge(); rebuildMenu() }
    @objc func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled: try service.unregister()
            case .requiresApproval: break
            default: try service.register()
            }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            let a = NSAlert()
            a.messageText = "Не удалось изменить автозапуск"
            a.informativeText = error.localizedDescription
            a.runModal()
        }
        // Пользователь запретил автозапуск в настройках: включить его можно только там.
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
    @objc func quit() { NSApp.terminate(nil) }
}

// Диагностика без управления курсором: EdgeGlide --probe
if CommandLine.arguments.contains("--probe") {
    var frames = 0
    Trackpads.shared.onFrame = { _, t in
        frames += 1
        if frames % 25 == 1 { print(t.map { String(format: "id %d  x %.3f  y %.3f", $0.id, $0.x, $0.y) }) }
    }
    print("тачпадов:", Trackpads.shared.start(), Trackpads.shared.sizes.values.map { "\($0.w)x\($0.h) мм" })
    RunLoop.main.run(until: Date() + 8)
    print("кадров:", frames)
    exit(0)
}

let delegate = App()
NSApplication.shared.delegate = delegate
NSApp.setActivationPolicy(.accessory)
NSApp.run()
