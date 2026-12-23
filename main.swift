// Underboard: silence the MacBook's built-in keyboard while a chosen external keyboard is attached.
import AppKit
import IOKit.hid

// The external keyboard to watch for.
let externalVendorID = 0xCA04
let externalProductID = 0x0004

/// Blank (or restore) every key on the built-in keyboard, using macOS's own hidutil.
/// The top row's brightness, media and volume functions are not in this range, so they keep working.
func setBuiltInKeyboard(blanked: Bool) {
    let noEvent = 0x7_0000_0000
    let keys = Array(0x7_0000_0004...0x7_0000_00A4)  // letters, digits, F-keys, keypad
        + Array(0x7_0000_00E0...0x7_0000_00E7)       // modifiers
        + [0xFF_0000_0003]                           // fn / globe
    let mapping = (blanked ? keys : []).map {
        "{\"HIDKeyboardModifierMappingSrc\":\($0),\"HIDKeyboardModifierMappingDst\":\(noEvent)}"
    }
    let hidutil = Process()
    hidutil.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
    hidutil.arguments = [
        "property", "--matching", #"{"Product":"Apple Internal Keyboard / Trackpad"}"#,
        "--set", "{\"UserKeyMapping\":[\(mapping.joined(separator: ","))]}",
    ]
    hidutil.standardOutput = FileHandle.nullDevice
    do {
        try hidutil.run()
        hidutil.waitUntilExit()
        if hidutil.terminationStatus != 0 { NSLog("hidutil exited %d", hidutil.terminationStatus) }
    } catch {
        NSLog("could not run hidutil: %@", error.localizedDescription)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let hidManager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let stateLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    var attached = Set<IOHIDDevice>()  // one keyboard can appear as several HID devices

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Underboard")
        let menu = NSMenu()
        menu.addItem(stateLine)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Hide Icon", action: #selector(hideIcon), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quit Underboard", action: #selector(NSApplication.terminate), keyEquivalent: "")
        statusItem.menu = menu
        statusItem.isVisible = !UserDefaults.standard.bool(forKey: "hideIcon")

        update()  // also clears a mapping left behind by a crash

        // Watching for devices, without opening them, needs no Input Monitoring permission.
        let match = [kIOHIDVendorIDKey: externalVendorID, kIOHIDProductIDKey: externalProductID]
        IOHIDManagerSetDeviceMatching(hidManager, match as CFDictionary)
        let me = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(hidManager, { context, _, _, device in
            let app = Unmanaged<AppDelegate>.fromOpaque(context!).takeUnretainedValue()
            app.attached.insert(device)
            app.update()
        }, me)
        IOHIDManagerRegisterDeviceRemovalCallback(hidManager, { context, _, _, device in
            let app = Unmanaged<AppDelegate>.fromOpaque(context!).takeUnretainedValue()
            app.attached.remove(device)
            app.update()
        }, me)
        IOHIDManagerScheduleWithRunLoop(hidManager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
    }

    func update() {
        setBuiltInKeyboard(blanked: !attached.isEmpty)
        stateLine.title = attached.isEmpty ? "Built-in keyboard: on" : "Built-in keyboard: off"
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
