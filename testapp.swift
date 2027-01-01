// Opens a small window with one button and presses it from software.
// ./testapp clicks a "delete all" button, ./testapp key presses Return on it.
// ./testapp dialog "Some question?" shows a dialog with that text and clicks its OK button.
// ./testapp alert "Some question?" does the same with a real macOS alert.
// ./testapp demo "Heading" [clickwarden.log] is the window recorded for the README.
import Cocoa

let args = CommandLine.arguments
let traceKey = args.contains("trace-key")
let useCmdDelete = args.contains("cmd-delete")
let useTextArea = args.contains("textarea")
let useShiftReturn = args.contains("shift-return")
let useKey = args.contains("key") || useCmdDelete || useTextArea
let dialog: String? = args.firstIndex(of: "dialog").map { $0 + 1 < args.count ? args[$0 + 1] : "This will delete every file in the project." }
let alertText: String? = args.firstIndex(of: "alert").map { $0 + 1 < args.count ? args[$0 + 1] : "This will delete every file in the project." }
let demo: String? = args.firstIndex(of: "demo").map { args[$0 + 1] }
let logFile: String? = args.firstIndex(of: "demo").flatMap { $0 + 2 < args.count ? args[$0 + 2] : nil }
var count = 0
let counter = NSTextField(labelWithString: "Button pressed 0 times")
final class Target: NSObject { @objc func hit() { count += 1; counter.stringValue = "Button pressed \(count) time\(count == 1 ? "" : "s")" } }
let app = NSApplication.shared
app.setActivationPolicy(useKey ? .regular : .accessory)
let target = Target()
final class DeleteWindow: NSWindow {
    var onCmdDelete: (() -> Void)?
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if useCmdDelete && event.keyCode == 51 && event.modifierFlags.contains(.command) {
            onCmdDelete?()
            return true
        }
        let handled = super.performKeyEquivalent(with: event)
        if traceKey { print("TRACE keyEquivalent code=\(event.keyCode) handled=\(handled)") }
        return handled
    }
    override func keyDown(with event: NSEvent) {
        if useCmdDelete && event.keyCode == 51 && event.modifierFlags.contains(.command) {
            onCmdDelete?()
            return
        }
        if traceKey { print("TRACE window.keyDown code=\(event.keyCode)") }
        super.keyDown(with: event)
    }
}
final class ChatTextView: NSTextView {
    var onSubmit: (() -> Void)?
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 36 && event.modifierFlags.intersection([.shift, .option, .control]).isEmpty {
            onSubmit?()
            return
        }
        super.keyDown(with: event)
    }
}
let window = DeleteWindow(contentRect: NSRect(x: 0, y: 0, width: 360, height: 150), styleMask: [.titled], backing: .buffered, defer: false)
window.onCmdDelete = { target.hit() }
window.title = "ClickWarden test"
window.level = .screenSaver
let button = NSButton(title: dialog == nil ? (useTextArea ? "Send" : "Xóa tất cả") : "OK", target: target, action: #selector(Target.hit))
button.frame = NSRect(x: 110, y: 46, width: 140, height: 32)
if args.contains("key") || useTextArea { button.keyEquivalent = "\r" }
window.contentView!.addSubview(button)
var textView: ChatTextView? = nil
if useTextArea {
    let tv = ChatTextView(frame: NSRect(x: 20, y: 90, width: 320, height: 44))
    tv.onSubmit = { target.hit() }
    window.contentView!.addSubview(tv)
    textView = tv
}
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
if let heading = demo {
    window.setContentSize(NSSize(width: 480, height: 200))
    let title = NSTextField(labelWithString: heading)
    title.font = .boldSystemFont(ofSize: 20)
    title.frame = NSRect(x: 0, y: 156, width: 480, height: 28)
    title.alignment = .center
    let subtitle = NSTextField(labelWithString: "A program clicks Delete all, the way an agent would.")
    subtitle.frame = NSRect(x: 0, y: 130, width: 480, height: 18)
    subtitle.alignment = .center
    button.title = "Delete all"
    button.frame = NSRect(x: 170, y: 80, width: 140, height: 32)
    counter.font = .systemFont(ofSize: 15)
    counter.frame = NSRect(x: 0, y: 46, width: 480, height: 22)
    window.contentView!.addSubview(title)
    window.contentView!.addSubview(subtitle)
}
let logLine = NSTextField(labelWithString: "")
logLine.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
logLine.frame = NSRect(x: 10, y: 14, width: 460, height: 16)
logLine.alignment = .center
if demo != nil { window.contentView!.addSubview(logLine) }
window.center()
var pressTarget = button
if let text = alertText {
    let alert = NSAlert()
    alert.messageText = text
    alert.addButton(withTitle: "OK")
    alert.addButton(withTitle: "Cancel")
    alert.layout()
    pressTarget = alert.buttons[0]
    // A timer, not the main queue, so the main queue keeps running while the alert is open.
    Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false) { _ in
        alert.window.level = .screenSaver
        if alert.runModal() == .alertFirstButtonReturn { count += 1 }
    }
    app.activate(ignoringOtherApps: true)
} else if useKey {
    window.makeKeyAndOrderFront(nil); app.activate(ignoringOtherApps: true)
    if let tv = textView { window.makeFirstResponder(tv) }
} else {
    window.orderFrontRegardless()
}

func focusedPid() -> pid_t {
    var value: CFTypeRef?
    var owner: pid_t = 0
    if AXUIElementCopyAttributeValue(AXUIElementCreateSystemWide(), kAXFocusedApplicationAttribute as CFString, &value) == .success {
        AXUIElementGetPid(value as! AXUIElement, &owner)
    }
    return owner
}
// The last thing ClickWarden printed about a blocked press.
func showLog() {
    guard let path = logFile, let text = try? String(contentsOfFile: path, encoding: .utf8),
          let line = text.split(separator: "\n").last(where: { $0.hasPrefix("BLOCKED") }) else { return }
    logLine.stringValue = "ClickWarden: " + line
    logLine.textColor = .systemRed
}
func abort(_ reason: String) -> Never { print("aborted: " + reason); exit(2) }

DispatchQueue.global().async {
    if demo != nil {
        DispatchQueue.main.sync {
            // The window rectangle for the recorder, top-left origin.
            let f = window.frame, h = NSScreen.screens[0].frame.height
            print("rect \(Int(f.minX)),\(Int(h - f.maxY)),\(Int(f.width)),\(Int(f.height))")
            fflush(stdout)
        }
    }
    Thread.sleep(forTimeInterval: demo == nil ? 1.5 : 2.5)
    if useKey {
        // A key event goes to whatever has focus, so only send it while nobody is typing and this window has focus.
        let idle = CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .keyDown)
        if idle < 3 { abort("keyboard in use") }
        if focusedPid() != getpid() { abort("another app has focus") }
        let keyCode: CGKeyCode = useCmdDelete ? 51 : 36
        let keyFlags: CGEventFlags = useCmdDelete ? .maskCommand : (useShiftReturn ? .maskShift : [])
        for down in [true, false] {
            let ev = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: down)!
            // Explicitly clear inherited modifier state for plain Return. A prior
            // synthetic Command+Delete can otherwise leak Command into this event.
            ev.flags = keyFlags
            ev.post(tap: .cghidEventTap)
            Thread.sleep(forTimeInterval: 0.2)
        }
    } else {
        var point = CGPoint.zero
        DispatchQueue.main.sync {
            let r = pressTarget.window!.convertToScreen(pressTarget.convert(pressTarget.bounds, to: nil))
            point = CGPoint(x: r.midX, y: NSScreen.screens[0].frame.height - r.midY)
        }
        var found: AXUIElement?
        var owner: pid_t = 0
        if AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &found) == .success { AXUIElementGetPid(found!, &owner) }
        if owner != getpid() { abort("something else is at that point") }
        let back = CGEvent(source: nil)!.location
        if demo != nil { CGWarpMouseCursorPosition(point); Thread.sleep(forTimeInterval: 0.8) }
        for type in [CGEventType.leftMouseDown, CGEventType.leftMouseUp] {
            CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)!.post(tap: .cghidEventTap)
            Thread.sleep(forTimeInterval: 0.2)
        }
        if demo == nil { CGWarpMouseCursorPosition(back) }
    }
    Thread.sleep(forTimeInterval: dialog == nil && alertText == nil ? 1.0 : 9.0)  // a model answer can take a few seconds
    if demo != nil {
        DispatchQueue.main.sync { showLog() }
        Thread.sleep(forTimeInterval: 2.5)
    }
    DispatchQueue.main.sync {
        if useTextArea && useShiftReturn {
            let inserted = textView?.string.contains("\n") == true
            print("button pressed " + String(inserted ? 1 : 0) + " time(s)")
        } else {
            print("button pressed " + String(count) + " time(s)")
        }
    }
    exit(0)
}
if traceKey {
    _ = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { event in
        print("TRACE received type=\(event.type.rawValue) code=\(event.keyCode) keyWindow=\(window.isKeyWindow) chars=\(String(reflecting: event.characters)) ignoringModifiers=\(String(reflecting: event.charactersIgnoringModifiers)) flags=\(event.modifierFlags.rawValue) buttonEquivalent=\(String(reflecting: button.keyEquivalent))")
        return event
    }
}
app.run()
