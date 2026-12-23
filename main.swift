// Underboard: silence the MacBook's built-in keyboard while a chosen external keyboard is attached.
import AppKit
import IOKit.hid
import IOKit.hidsystem
import ServiceManagement

// The external keyboard to watch for.
let externalVendorID = 0xCA04
let externalProductID = 0x0004

/// Blank (or restore) every key on the built-in keyboard, the way `hidutil` does.
/// The top row's brightness, media and volume functions are not in this range, so they keep working.
/// Without the Input Monitoring permission macOS stores the mapping but does not apply it.
func setBuiltInKeyboard(blanked: Bool) {
    let noEvent = 0x7_0000_0000
    let keys = Array(0x7_0000_0004...0x7_0000_00A4)  // letters, digits, F-keys, keypad
        + Array(0x7_0000_00E0...0x7_0000_00E7)       // modifiers
        + [0xFF_0000_0003]                           // fn / globe
    let mapping = (blanked ? keys : []).map {
        [kIOHIDKeyboardModifierMappingSrcKey: $0, kIOHIDKeyboardModifierMappingDstKey: noEvent]
    }
    let client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
    let services = IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient] ?? []
    for service in services
    where IOHIDServiceClientCopyProperty(service, kIOHIDProductKey as CFString) as? String
        == "Apple Internal Keyboard / Trackpad" {
        IOHIDServiceClientSetProperty(service, kIOHIDUserKeyUsageMapKey as CFString, mapping as CFArray)
    }
}

/// Matches the external keyboard in the device registry. Looking there needs no permission.
func externalKeyboard() -> CFDictionary {
    let match = IOServiceMatching(kIOHIDDeviceKey) as NSMutableDictionary
    match[kIOHIDVendorIDKey] = externalVendorID
    match[kIOHIDProductIDKey] = externalProductID
    return match
}

func isExternalKeyboardAttached() -> Bool {
    let service = IOServiceGetMatchingService(kIOMainPortDefault, externalKeyboard())
    IOObjectRelease(service)
    return service != 0
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let stateLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Underboard")
        let menu = NSMenu()
        menu.addItem(stateLine)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Start at Login", action: #selector(toggleLogin), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Hide Icon", action: #selector(hideIcon), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quit Underboard", action: #selector(NSApplication.terminate), keyEquivalent: "")
        statusItem.menu = menu
        statusItem.isVisible = !UserDefaults.standard.bool(forKey: "hideIcon")

        update()  // also clears a mapping left behind by a crash

        let port = IONotificationPortCreate(kIOMainPortDefault)
        IONotificationPortSetDispatchQueue(port, .main)
        for event in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            let changed: IOServiceMatchingCallback = { context, iterator in
                Unmanaged<AppDelegate>.fromOpaque(context!).takeUnretainedValue().devicesChanged(iterator)
            }
            var iterator: io_iterator_t = 0
            IOServiceAddMatchingNotification(
                port, event, externalKeyboard(), changed, Unmanaged.passUnretained(self).toOpaque(), &iterator)
            devicesChanged(iterator)
        }
    }

    func devicesChanged(_ iterator: io_iterator_t) {
        while case let device = IOIteratorNext(iterator), device != 0 { IOObjectRelease(device) }  // re-arms it
        update()
    }

    func update() {
        let attached = isExternalKeyboardAttached()
        setBuiltInKeyboard(blanked: attached)
        stateLine.title = attached ? "Built-in keyboard: off" : "Built-in keyboard: on"
    }

    @objc func toggleLogin() {
        let login = SMAppService.mainApp
        do {
            if login.status == .enabled { try login.unregister() } else { try login.register() }
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    // Runs each time the menu opens, so the checkmark also follows changes made in System Settings.
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == #selector(toggleLogin) {
            item.state = SMAppService.mainApp.status == .enabled ? .on : .off
        }
        return true
    }

    @objc func hideIcon() {
        UserDefaults.standard.set(true, forKey: "hideIcon")
        statusItem.isVisible = false
    }

    // Opening the app again while it is running brings the icon back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        UserDefaults.standard.set(false, forKey: "hideIcon")
        statusItem.isVisible = true
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        setBuiltInKeyboard(blanked: false)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
