// Opens a small window with one destructive-looking button and presses it from software.
// ./testapp clicks it, ./testapp key presses Return.
import Cocoa

let useKey = CommandLine.arguments.contains("key")
var count = 0
final class Target: NSObject { @objc func hit() { count += 1 } }
let app = NSApplication.shared
app.setActivationPolicy(useKey ? .regular : .accessory)
let target = Target()
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 260, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
window.title = "ClickWarden test"
window.level = .screenSaver
let button = NSButton(title: "Xóa tất cả", target: target, action: #selector(Target.hit))
button.frame = NSRect(x: 60, y: 34, width: 140, height: 32)
if useKey { button.keyEquivalent = "\r" }
window.contentView!.addSubview(button)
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
    Thread.sleep(forTimeInterval: 1.0)
    DispatchQueue.main.sync { print("button pressed " + String(count) + " time(s)") }
    exit(0)
}
app.run()
