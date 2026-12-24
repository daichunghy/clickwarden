// Opens a small window with one destructive-looking button and clicks it from software.
import Cocoa

var count = 0
final class Target: NSObject { @objc func hit() { count += 1 } }
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let target = Target()
let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 260, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
window.title = "ClickWarden test"
window.level = .screenSaver
let button = NSButton(title: "Xóa tất cả", target: target, action: #selector(Target.hit))
button.frame = NSRect(x: 60, y: 34, width: 140, height: 32)
window.contentView!.addSubview(button)
window.center()
window.orderFrontRegardless()

DispatchQueue.global().async {
    Thread.sleep(forTimeInterval: 1.5)
    var point = CGPoint.zero
    DispatchQueue.main.sync {
        let r = window.convertToScreen(button.convert(button.bounds, to: nil))
        point = CGPoint(x: r.midX, y: NSScreen.screens[0].frame.height - r.midY)
    }
    var found: AXUIElement?
    var owner: pid_t = 0
    if AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &found) == .success { AXUIElementGetPid(found!, &owner) }
    if owner != getpid() { print("aborted: something else is at that point"); exit(2) }
    let back = CGEvent(source: nil)!.location
    for type in [CGEventType.leftMouseDown, CGEventType.leftMouseUp] {
        CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)!.post(tap: .cghidEventTap)
        Thread.sleep(forTimeInterval: 0.2)
    }
    Thread.sleep(forTimeInterval: 1.0)
    CGWarpMouseCursorPosition(back)
    DispatchQueue.main.sync { print("button pressed " + String(count) + " time(s)") }
    exit(0)
}
app.run()
