// ClickWarden: stops clicks that software (not your hand) makes on risky buttons.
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
func label(at point: CGPoint) -> String {
    let system = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(system, 0.3)
    var found: AXUIElement?
    guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &found) == .success, let element = found else { return "" }
    var texts: [String] = []
    for name in [kAXTitleAttribute, kAXDescriptionAttribute] { if let t = attribute(element, name) as? String { texts.append(t) } }
    if attribute(element, kAXRoleAttribute) as? String == kAXStaticTextRole, let t = attribute(element, kAXValueAttribute) as? String { texts.append(t) }
    return texts.joined(separator: " ")
}

var tap: CFMachPort?
var dropNextUp = false
var blockOn = true

func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
    let pass = Unmanaged.passUnretained(event)
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { CGEvent.tapEnable(tap: tap!, enable: true); return pass }
    let pid = event.getIntegerValueField(.eventSourceUnixProcessID)
    if pid == 0 { return pass }  // a real mouse or trackpad
    if type == .leftMouseUp { if dropNextUp { dropNextUp = false; return nil }; return pass }
    let text = label(at: event.location)
    guard let word = riskyWord(text) else { return pass }
    print((blockOn ? "BLOCKED" : "WOULD BLOCK") + " pid=" + String(pid) + " word=" + word + " button=" + text)
    fflush(stdout)
    if !blockOn { return pass }
    NSSound.beep()
    dropNextUp = true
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
let mask = CGEventMask((1 << CGEventType.leftMouseDown.rawValue) | (1 << CGEventType.leftMouseUp.rawValue))
tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
                        callback: { _, type, event, _ in handle(type, event) }, userInfo: nil)
guard let port = tap else { print("ClickWarden needs Accessibility permission: System Settings, Privacy and Security, Accessibility."); exit(1) }
CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
if let i = args.firstIndex(of: "--seconds"), i + 1 < args.count, let s = Double(args[i + 1]) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { exit(0) } }
print(blockOn ? "ClickWarden is on." : "ClickWarden is watching (dry run)."); fflush(stdout)
CFRunLoopRun()
