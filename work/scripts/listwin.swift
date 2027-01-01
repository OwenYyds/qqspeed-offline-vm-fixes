import CoreGraphics
import Foundation
let opts: CGWindowListOption = [.optionAll]
if let arr = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] {
  for w in arr {
    let owner = w[kCGWindowOwnerName as String] as? String ?? ""
    let name = w[kCGWindowName as String] as? String ?? ""
    let num = w[kCGWindowNumber as String] as? Int ?? -1
    let layer = w[kCGWindowLayer as String] as? Int ?? -1
    let pid = w[kCGWindowOwnerPID as String] as? Int ?? -1
    let bounds = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
    let alpha = w[kCGWindowAlpha as String] as? Double ?? -1
    let on = w[kCGWindowIsOnscreen as String] as? Int ?? 0
    if owner.contains("Parallels") || owner.contains("QQ") || owner.contains("飞车") || layer == 0 {
      print("id=\(num) pid=\(pid) layer=\(layer) on=\(on) alpha=\(alpha) owner=[\(owner)] name=[\(name)] bounds=\(bounds)")
    }
  }
}
