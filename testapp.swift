// Opens a small window with one button and presses it from software.
// ./testapp clicks a "delete all" button, ./testapp key presses Return on it.
// ./testapp dialog "Some question?" shows a dialog with that text and clicks its OK button.
import Cocoa

let args = CommandLine.arguments
let useKey = args.contains("key")
let dialog: String? = args.firstIndex(of: "dialog").map { $0 + 1 < args.count ? args[$0 + 1] : "This will delete every file in the project." }
var count = 0
let counter = NSTextField(labelWithString: "Button pressed 0 times")
final class Target: NSObject { @objc func hit() { count += 1; counter.stringValue = "Button pressed \(count) time\(count == 1 ? "" : "s")" } }
let app = NSApplication.shared
app.setActivationPolicy(useKey ? .regular : .accessory)
let target = Target()
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 360, height: 150), styleMask: [.titled], backing: .buffered, defer: false)
window.title = "ClickWarden test"
window.level = .screenSaver
let button = NSButton(title: dialog == nil ? "Xóa tất cả" : "OK", target: target, action: #selector(Target.hit))
button.frame = NSRect(x: 110, y: 46, width: 140, height: 32)
if useKey { button.keyEquivalent = "\r" }
window.contentView!.addSubview(button)
counter.frame = NSRect(x: 20, y: 14, width: 320, height: 18)
counter.alignment = .center
window.contentView!.addSubview(counter)
if let text = dialog {
    window.setAccessibilitySubrole(.dialog)
    let message = NSTextField(wrappingLabelWithString: text)
    message.frame = NSRect(x: 20, y: 90, width: 320, height: 44)
    message.alignment = .center
    window.contentView!.addSubview(message)
}
window.center()
if useKey { window.makeKeyAndOrderFront(nil); app.activate(ignoringOtherApps: true) } else { window.orderFrontRegardless() }

func focusedPid() -> pid_t {
    var value: CFTypeRef?
    var owner: pid_t = 0
    if AXUIElementCopyAttributeValue(AXUIElementCreateSystemWide(), kAXFocusedApplicationAttribute as CFString, &value) == .success {
        AXUIElementGetPid(value as! AXUIElement, &owner)
    }
    return owner
}
func abort(_ reason: String) -> Never { print("aborted: " + reason); exit(2) }

DispatchQueue.global().async {
    Thread.sleep(forTimeInterval: 1.5)
    if useKey {
        // A Return key goes to whatever has focus, so only send it while nobody is typing and this window has focus.
        let idle = CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .keyDown)
        if idle < 3 { abort("keyboard in use") }
        if focusedPid() != getpid() { abort("another app has focus") }
        for down in [true, false] {
            CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: down)!.post(tap: .cghidEventTap)
            Thread.sleep(forTimeInterval: 0.2)
        }
    } else {
        var point = CGPoint.zero
        DispatchQueue.main.sync {
            let r = window.convertToScreen(button.convert(button.bounds, to: nil))
            point = CGPoint(x: r.midX, y: NSScreen.screens[0].frame.height - r.midY)
        }
        var found: AXUIElement?
        var owner: pid_t = 0
        if AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &found) == .success { AXUIElementGetPid(found!, &owner) }
        if owner != getpid() { abort("something else is at that point") }
        let back = CGEvent(source: nil)!.location
        for type in [CGEventType.leftMouseDown, CGEventType.leftMouseUp] {
            CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)!.post(tap: .cghidEventTap)
            Thread.sleep(forTimeInterval: 0.2)
        }
        CGWarpMouseCursorPosition(back)
    }
    Thread.sleep(forTimeInterval: dialog == nil ? 1.0 : 9.0)  // a model answer can take a few seconds
    DispatchQueue.main.sync { print("button pressed " + String(count) + " time(s)") }
    exit(0)
}
app.run()
