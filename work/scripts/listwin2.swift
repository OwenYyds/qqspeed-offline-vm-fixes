import CoreGraphics
import Foundation
if let arr = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] {
  for w in arr {
    let pid = w[kCGWindowOwnerPID as String] as? Int ?? -1
    let owner = w[kCGWindowOwnerName as String] as? String ?? ""
    let name = w[kCGWindowName as String] as? String ?? ""
    let num = w[kCGWindowNumber as String] as? Int ?? -1
    let layer = w[kCGWindowLayer as String] as? Int ?? -1
    let bounds = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
    let on = w[kCGWindowIsOnscreen as String] as? Int ?? 0
    if pid == 46481 || pid == 19511 || owner.contains("飞车") || owner.contains("QQ") || name.contains("飞车") {
      print("id=\(num) pid=\(pid) layer=\(layer) on=\(on) owner=[\(owner)] name=[\(name)] bounds=\(bounds)")
    }
  }
}
