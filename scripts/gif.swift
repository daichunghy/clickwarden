// swift scripts/gif.swift <folder of PNG frames> <out.gif>: joins frames, keeping their real timing.
import Cocoa
import ImageIO

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])
    .filter { $0.pathExtension == "png" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
let times = files.map { try! $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate! }
let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: CommandLine.arguments[2]) as CFURL, "com.compuserve.gif" as CFString, files.count, nil)!
CGImageDestinationSetProperties(out, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
for (i, file) in files.enumerated() {
    let image = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(file as CFURL, nil)!, 0, nil)!
    let delay = i + 1 < files.count ? min(times[i + 1].timeIntervalSince(times[i]), 1.0) : 2.0
    CGImageDestinationAddImage(out, image, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay]] as CFDictionary)
}
if !CGImageDestinationFinalize(out) { exit(1) }
