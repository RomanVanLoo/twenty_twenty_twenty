import Cocoa
import UserNotifications

@MainActor
final class EyeStrainController: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    private let breakInterval: TimeInterval = 20 * 60

    private var statusItem: NSStatusItem!
    private var statusMenuItem: NSMenuItem!
    private var pauseResumeItem: NSMenuItem!
    private var timer: Timer?

    private var elapsed: TimeInterval = 0
    private var screenLocked = false
    private var screenAsleep = false
    private var userPaused = false

    private var isActive: Bool { !screenLocked && !screenAsleep && !userPaused }

    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
        requestNotificationPermission()
        buildStatusItem()
        registerScreenObservers()
        startTicking()
        refreshMenu()
    }

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "eye", accessibilityDescription: "20-20-20 Eye Strain")
            image?.isTemplate = true
            button.image = image
        }

        let menu = NSMenu()
        statusMenuItem = NSMenuItem(title: "Next break in 20:00", action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)
        menu.addItem(.separator())

        pauseResumeItem = NSMenuItem(title: "Pause", action: #selector(togglePause), keyEquivalent: "")
        pauseResumeItem.target = self
        menu.addItem(pauseResumeItem)

        let resetItem = NSMenuItem(title: "Reset Timer", action: #selector(resetTimer), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        let testItem = NSMenuItem(title: "Send Test Notification", action: #selector(sendTestNotification), keyEquivalent: "")
        testItem.target = self
        menu.addItem(testItem)

        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error { NSLog("Notification authorization error: \(error)") }
            if !granted { NSLog("Notification permission not granted") }
        }
    }

    private func registerScreenObservers() {
        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(self, selector: #selector(screenLockedHandler),
                        name: .init("com.apple.screenIsLocked"), object: nil)
        dnc.addObserver(self, selector: #selector(screenUnlockedHandler),
                        name: .init("com.apple.screenIsUnlocked"), object: nil)

        let wnc = NSWorkspace.shared.notificationCenter
        wnc.addObserver(self, selector: #selector(screensSlept),
                        name: NSWorkspace.screensDidSleepNotification, object: nil)
        wnc.addObserver(self, selector: #selector(screensWoke),
                        name: NSWorkspace.screensDidWakeNotification, object: nil)
        wnc.addObserver(self, selector: #selector(systemSlept),
                        name: NSWorkspace.willSleepNotification, object: nil)
        wnc.addObserver(self, selector: #selector(systemWoke),
                        name: NSWorkspace.didWakeNotification, object: nil)
    }

    @objc private func screenLockedHandler() {
        screenLocked = true
        refreshMenu()
    }

    @objc private func screenUnlockedHandler() {
        screenLocked = false
        elapsed = 0
        refreshMenu()
    }

    @objc private func screensSlept() {
        screenAsleep = true
        refreshMenu()
    }

    @objc private func screensWoke() {
        screenAsleep = false
        elapsed = 0
        refreshMenu()
    }

    @objc private func systemSlept() {
        screenAsleep = true
        refreshMenu()
    }

    @objc private func systemWoke() {
        screenAsleep = false
        elapsed = 0
        refreshMenu()
    }

    @objc private func togglePause() {
        userPaused.toggle()
        pauseResumeItem.title = userPaused ? "Resume" : "Pause"
        refreshMenu()
    }

    @objc private func resetTimer() {
        elapsed = 0
        refreshMenu()
    }

    @objc private func sendTestNotification() {
        sendBreakNotification()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func startTicking() {
        let t = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isActive else {
            refreshMenu()
            return
        }
        elapsed += 1
        if elapsed >= breakInterval {
            elapsed = 0
            sendBreakNotification()
        }
        refreshMenu()
    }

    private func refreshMenu() {
        if userPaused {
            statusMenuItem.title = "Paused"
        } else if screenAsleep {
            statusMenuItem.title = "Idle (display asleep)"
        } else if screenLocked {
            statusMenuItem.title = "Idle (screen locked)"
        } else {
            let remaining = max(0, Int(breakInterval - elapsed))
            let m = remaining / 60
            let s = remaining % 60
            statusMenuItem.title = String(format: "Next break in %d:%02d", m, s)
        }
    }

    private func sendBreakNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Time to look away"
        content.body = "Look at something 20+ feet (6+ m) away for 20+ seconds."
        content.sound = .default

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { NSLog("Failed to deliver notification: \(error)") }
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = EyeStrainController()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
