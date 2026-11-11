// 연결된 모니터들의 위치를 전체 화면 대비 비율로 출력한다 (왼쪽부터). start.sh가 web/displays.json으로 저장한다.
import CoreGraphics
var n: UInt32 = 0
var ids = [CGDirectDisplayID](repeating: 0, count: 16)
CGGetActiveDisplayList(16, &ids, &n)
let r = ids[0..<Int(n)].map { CGDisplayBounds($0) }
let u = r.reduce(CGRect.null) { $0.union($1) }
let j = r.sorted { $0.minX < $1.minX }.map {
  "{\"x\":\(($0.minX - u.minX) / u.width),\"y\":\(($0.minY - u.minY) / u.height),\"w\":\($0.width / u.width),\"h\":\($0.height / u.height)}"
}
print("[" + j.joined(separator: ",") + "]")
