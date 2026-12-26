import Foundation

enum JSONValue: Codable, Equatable {
  case null, bool(Bool), num(Double), str(String), arr([JSONValue]), obj([String: JSONValue])
  init(from d: Decoder) throws {
    let c = try d.singleValueContainer()
    if c.decodeNil() { self = .null }
    else if let v = try? c.decode(Bool.self) { self = .bool(v) }
    else if let v = try? c.decode(Double.self) { self = .num(v) }
    else if let v = try? c.decode(String.self) { self = .str(v) }
    else if let v = try? c.decode([JSONValue].self) { self = .arr(v) }
    else { self = .obj(try c.decode([String: JSONValue].self)) }
  }
  func encode(to e: Encoder) throws {
    var c = e.singleValueContainer()
    switch self {
    case .null: try c.encodeNil()
    case .bool(let v): try c.encode(v)
    case .num(let v): try c.encode(v)
    case .str(let v): try c.encode(v)
    case .arr(let v): try c.encode(v)
    case .obj(let v): try c.encode(v)
    }
  }
  var s: String { if case .str(let v) = self { return v }; return "" }
  var n: Double? {
    if case .num(let v) = self { return v }
    if case .str(let v) = self { return Double(v) }
    return nil
  }
  var o: [String: JSONValue] { if case .obj(let v) = self { return v }; return [:] }
  var a: [JSONValue] { if case .arr(let v) = self { return v }; return [] }
  var isTrue: Bool { self == .bool(true) }
}

typealias Row = [String: JSONValue]

func fmtL(_ v: Double) -> String {
  let f = NumberFormatter()
  f.numberStyle = .decimal
  f.maximumFractionDigits = 2
  f.minimumFractionDigits = 0
  return f.string(from: NSNumber(value: v)) ?? String(v)
}
func fmtTime(_ t: String) -> String { t.replacingOccurrences(of: "T", with: " ") }
func dayString(_ d: Date) -> String {
  let f = DateFormatter()
  f.dateFormat = "yyyy-MM-dd"
  f.locale = Locale(identifier: "en_US_POSIX")
  return f.string(from: d)
}
