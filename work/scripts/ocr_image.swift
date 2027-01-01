import Foundation
import Vision
import AppKit
let path = CommandLine.arguments[1]
guard let img = NSImage(contentsOfFile: path) else { fatalError("image") }
var rect = NSRect(origin: .zero, size: img.size)
guard let cg = img.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { fatalError("cg") }
let req = VNRecognizeTextRequest()
req.recognitionLevel = .accurate
req.recognitionLanguages = ["zh-Hans", "en-US"]
req.usesLanguageCorrection = true
let handler = VNImageRequestHandler(cgImage: cg, options: [:])
try handler.perform([req])
for o in (req.results ?? []) {
  if let s = o.topCandidates(1).first?.string {
    let b = o.boundingBox
    print(String(format:"%.2f %.2f %.2f %.2f\t%@", b.minX,b.minY,b.width,b.height,s))
  }
}
