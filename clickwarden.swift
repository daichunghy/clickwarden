// ClickWarden: stops clicks and key presses that software (not your hand) makes on risky buttons.
import Cocoa

let riskyWords = ["delete", "remove", "erase", "empty trash", "send", "pay", "buy", "purchase", "transfer", "publish", "unsubscribe",
                  "xóa", "xoá", "gửi", "thanh toán", "mua", "chuyển tiền", "đặt hàng", "đăng bài", "hủy đăng ký"]

func words(_ s: String) -> String {
    let parts = s.precomposedStringWithCanonicalMapping.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
    return " " + parts.filter { !$0.isEmpty }.joined(separator: " ") + " "
}
func riskyWord(_ label: String) -> String? {
    let text = words(label)
    return riskyWords.first { text.contains(words($0)) }
}

func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    return AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success ? value : nil
}
func texts(of element: AXUIElement) -> String {
    var texts: [String] = []
    for name in [kAXTitleAttribute, kAXDescriptionAttribute] { if let t = attribute(element, name) as? String { texts.append(t) } }
    if attribute(element, kAXRoleAttribute) as? String == kAXStaticTextRole, let t = attribute(element, kAXValueAttribute) as? String { texts.append(t) }
    return texts.joined(separator: " ")
}
func child(_ parent: AXUIElement, _ name: String) -> AXUIElement? {
    guard let value = attribute(parent, name), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
    return (value as! AXUIElement)
}
func systemElement() -> AXUIElement {
    let system = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(system, 0.3)
    return system
}
func label(at point: CGPoint) -> String {
    var found: AXUIElement?
    guard AXUIElementCopyElementAtPosition(systemElement(), Float(point.x), Float(point.y), &found) == .success, let element = found else { return "" }
    return texts(of: element)
}

let returnKey: Int64 = 36, enterKey: Int64 = 76, spaceKey: Int64 = 49

// The button a key press would activate: the focused button, or for Return the default button of the focused window.
func label(forKey code: Int64, target: pid_t) -> String {
    // Ask the app that receives the key. The system-wide focused app query fails in a command line process.
    _ = systemElement()  // sets the Accessibility timeout for this process
    let pid = target > 0 ? target : NSWorkspace.shared.frontmostApplication?.processIdentifier ?? 0
    let app = AXUIElementCreateApplication(pid)
    let focused = child(app, kAXFocusedUIElementAttribute)
    let role = focused.flatMap { attribute($0, kAXRoleAttribute) as? String }
    if let button = focused, role == kAXButtonRole { return texts(of: button) }
    if code == spaceKey || role == kAXTextAreaRole { return "" }
    guard let window = child(app, kAXFocusedWindowAttribute),
          let button = child(window, kAXDefaultButtonAttribute) else { return "" }
    return texts(of: button)
}

var tap: CFMachPort?
var dropNextUp = false
var droppedKey: Int64 = -1
var blockOn = true

func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
    let pass = Unmanaged.passUnretained(event)
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { CGEvent.tapEnable(tap: tap!, enable: true); return pass }
    let pid = event.getIntegerValueField(.eventSourceUnixProcessID)
    if pid == 0 { return pass }  // a real mouse or trackpad
    let code = event.getIntegerValueField(.keyboardEventKeycode)
    let isKey = type == .keyDown
    let text: String
    switch type {
    case .leftMouseUp:
        if dropNextUp { dropNextUp = false; return nil }
        return pass
    case .keyUp:
        if code == droppedKey { droppedKey = -1; return nil }
        return pass
    case .leftMouseDown:
        text = label(at: event.location)
    case .keyDown:
        guard code == returnKey || code == enterKey || code == spaceKey else { return pass }
        text = label(forKey: code, target: pid_t(event.getIntegerValueField(.eventTargetUnixProcessID)))
    default:
        return pass
    }
    guard let word = riskyWord(text) else { return pass }
    print((blockOn ? "BLOCKED" : "WOULD BLOCK") + " pid=" + String(pid) + " word=" + word + (isKey ? " key" : "") + " button=" + text)
    fflush(stdout)
    if !blockOn { return pass }
    NSSound.beep()
    if isKey { droppedKey = code } else { dropNextUp = true }
    return nil
}

func selftest() -> Never {
    let cases: [(String, Bool)] = [("Delete", true), ("Send message", true), ("Xóa tất cả", true), ("Gửi", true), ("Thanh toán ngay", true),
        ("Empty Trash", true), ("Cancel", false), ("Đăng nhập", false), ("Payment history", false), ("Sender settings", false), ("Mở", false)]
    var failed = 0
    for (text, expected) in cases where (riskyWord(text) != nil) != expected { print("FAIL " + text); failed += 1 }
    print(String(cases.count - failed) + "/" + String(cases.count) + " passed")
    exit(failed == 0 ? 0 : 1)
}

let args = CommandLine.arguments
if args.contains("test") { selftest() }
blockOn = !args.contains("--dry")
let watched: [CGEventType] = [.leftMouseDown, .leftMouseUp, .keyDown, .keyUp]
let mask = watched.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
                        callback: { _, type, event, _ in handle(type, event) }, userInfo: nil)
guard let port = tap else { print("ClickWarden needs Accessibility permission: System Settings, Privacy and Security, Accessibility."); exit(1) }
CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
if let i = args.firstIndex(of: "--seconds"), i + 1 < args.count, let s = Double(args[i + 1]) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { exit(0) } }
print(blockOn ? "ClickWarden is on." : "ClickWarden is watching (dry run)."); fflush(stdout)
CFRunLoopRun()
