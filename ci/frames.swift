// swift ci/frames.swift <video> <folder> <from> <seconds> <pictures>: stills from a recording, to look at motion.
import AVFoundation
import AppKit

let a = CommandLine.arguments, asset = AVURLAsset(url: URL(filePath: a[1])), g = AVAssetImageGenerator(asset: asset), from = Double(a[3])!, length = Double(a[4])!, n = Int(a[5])!
g.requestedTimeToleranceBefore = .zero; g.requestedTimeToleranceAfter = .zero; g.maximumSize = CGSize(width: 660, height: 1500)
for i in 0..<n {
    let t = from + length * Double(i) / Double(n)
    guard let (image, _) = try? await g.image(at: CMTime(seconds: t, preferredTimescale: 600)) else { print("no frame at \(t)"); continue }
    try NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.9])!.write(to: URL(filePath: "\(a[2])/\(String(format: "%02d-at-%.2f", i, t)).jpg"))
}
