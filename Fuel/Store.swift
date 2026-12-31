import Foundation
import Security

// 大明油管家 iOS 原生核心版
// 云端接口（核对私有仓 products/fuel/v1.0.24 worker + ADMIN-API.md，2026-12-26）：
//   基址 https://daming-fuel-sync.ijw90000.workers.dev
//   管理员密钥请求头 x-admin-key（与同步口令 x-api-key 互不通用），App 内输入存 Keychain，不硬编码
//   GET  /admin/records?collection=refuels|usages|adjusts|equipments&limit=2000 -> {ok,collection,count,records}
//   GET  /admin/status -> {ok,counts,serverSeq,lastSyncAt,...}
//   POST /admin/usage  {plate|name, liters, operator, time?, km?, hours?, handler?, purpose?, note?, category?}
//        -> {ok, duplicate, record, equipment?}，duplicate=true 表示已记过、不重复记
//   POST /admin/refuel {operator, liters（必填，App 不设默认）, time?, supplier?, note?, bol?, fuelType?, meterBefore?, meterAfter?, handler?}
//        -> {ok, duplicate, record}
//   剩余油量按 H5 computeStock 同口径走账：进油+、用油-、校准对齐实测；预警提醒值缺省 5000L
//   （服务端 meta.lowThreshold 已设 5000，见 ADMIN-API 多用户节；App 内可改，只存本机）
@MainActor final class Store: ObservableObject {
  @Published var hasKey = false
  @Published var busy = false
  @Published var msg = ""
  @Published var usages: [Row] = []
  @Published var refuels: [Row] = []
  @Published var adjusts: [Row] = []
  @Published var equipments: [Row] = []
  @Published var lastRefresh: Date? = nil
  @Published var threshold: Double = 5000
  @Published var truncated = false

  @Published var base: String = UserDefaults.standard.string(forKey: "syncBase")
    ?? "https://daming-fuel-sync.ijw90000.workers.dev"

  func setBase(_ v: String) {
    base = v.trimmingCharacters(in: .whitespaces)
    UserDefaults.standard.set(base, forKey: "syncBase")
  }
  let tankCapacity: Double = 29000
  let operatorName = "沐葵"

  init() {
    hasKey = Keychain.load() != nil
    let t = UserDefaults.standard.double(forKey: "lowThreshold")
    if t > 0 { threshold = t }
  }

  func setThreshold(_ v: Double) {
    threshold = max(0, v)
    UserDefaults.standard.set(threshold, forKey: "lowThreshold")
  }

  // MARK: - 网络
  struct ApiError: Error { var text: String }

  func request(_ path: String, method: String, body: JSONValue?) async throws -> [String: JSONValue] {
    guard let key = Keychain.load(), !key.isEmpty else { throw ApiError(text: "请先在设置页输入管理员密钥") }
    var req = URLRequest(url: URL(string: base + path)!)
    req.httpMethod = method
    req.setValue("application/json", forHTTPHeaderField: "content-type")
    req.setValue(key, forHTTPHeaderField: "x-admin-key")
    if let body { req.httpBody = try JSONEncoder().encode(body) }
    req.timeoutInterval = 30
    let (d, resp) = try await URLSession.shared.data(for: req)
    let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
    let j = (try? JSONDecoder().decode(JSONValue.self, from: d))?.o ?? [:]
    if code == 401 { throw ApiError(text: "密钥不对（401），请在设置页核对后重试") }
    if code == 503 { throw ApiError(text: "服务端管理员密钥未配置（503）") }
    if j["ok"]?.isTrue != true {
      let m = j["msg"]?.s ?? ""
      throw ApiError(text: m.isEmpty ? "请求失败（HTTP \(code)）" : m)
    }
    return j
  }

  func verifyAndSaveKey(_ key: String) async -> Bool {
    let k = key.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !k.isEmpty else { msg = "密钥不能为空"; return false }
    Keychain.save(k)
    busy = true; defer { busy = false }
    do {
      _ = try await request("/admin/status", method: "GET", body: nil)
      hasKey = true
      msg = "密钥验证通过，已存入 Keychain"
      await refresh()
      return true
    } catch let e as ApiError {
      Keychain.delete(); hasKey = false; msg = e.text; return false
    } catch {
      Keychain.delete(); hasKey = false; msg = "无法连接云端，请检查网络"; return false
    }
  }

  func clearKey() {
    Keychain.delete()
    hasKey = false
    usages = []; refuels = []; adjusts = []; equipments = []
    msg = "密钥已清除"
  }

  func refresh() async {
    guard hasKey else { msg = "请先在设置页输入管理员密钥"; return }
    busy = true; defer { busy = false }
    do {
      var got: [String: [Row]] = [:]
      var trunc = false
      for c in ["refuels", "usages", "adjusts", "equipments"] {
        let j = try await request("/admin/records?collection=\(c)&limit=2000", method: "GET", body: nil)
        let rows = (j["records"]?.a ?? []).map { $0.o }
        got[c] = rows
        if rows.count >= 2000 { trunc = true }
      }
      saveFirstSyncSnapshotIfNeeded()
      refuels = got["refuels"] ?? []
      usages = got["usages"] ?? []
      adjusts = got["adjusts"] ?? []
      equipments = got["equipments"] ?? []
      truncated = trunc
      lastRefresh = Date()
      msg = trunc ? "已刷新（有集合达到 2000 条上限，剩余量可能不完整）" : "已刷新云端数据"
    } catch let e as ApiError {
      msg = e.text
    } catch {
      msg = "刷新失败：网络异常"
    }
  }

  // 首次同步前备份（设置页「恢复首次同步前备份」用；只存本机）
  func saveFirstSyncSnapshotIfNeeded() {
    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    let dir = docs.appendingPathComponent("backups", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let url = dir.appendingPathComponent("before_first_sync.json")
    guard !FileManager.default.fileExists(atPath: url.path) else { return }
    let snap: [String: JSONValue] = [
      "app": .str("大明油管家"), "version": .str(APP_VERSION),
      "exportedAt": .str(dayString(Date())),
      "usages": .arr(usages.map { .obj($0) }),
      "refuels": .arr(refuels.map { .obj($0) }),
      "adjusts": .arr(adjusts.map { .obj($0) }),
      "equipments": .arr(equipments.map { .obj($0) }),
    ]
    if let data = try? JSONEncoder().encode(JSONValue.obj(snap)) {
      try? data.write(to: url, options: .atomic)
    }
  }

  // MARK: - 剩余油量（与 H5 computeStock 同口径）
  var remaining: Double {
    struct Ev { var t: String; var ord: Int; var seq: Double; var kind: String; var liters: Double; var measured: Double }
    var evs: [Ev] = []
    for r in refuels { evs.append(Ev(t: r["time"]?.s ?? "", ord: 0, seq: r["updatedAt"]?.n ?? r["createdAt"]?.n ?? 0, kind: "refuel", liters: r["liters"]?.n ?? 0, measured: 0)) }
    for a in adjusts { evs.append(Ev(t: a["time"]?.s ?? "", ord: 1, seq: a["updatedAt"]?.n ?? a["createdAt"]?.n ?? 0, kind: "adjust", liters: 0, measured: a["measured"]?.n ?? 0)) }
    for u in usages { evs.append(Ev(t: u["time"]?.s ?? "", ord: 2, seq: u["updatedAt"]?.n ?? u["createdAt"]?.n ?? 0, kind: "usage", liters: u["liters"]?.n ?? 0, measured: 0)) }
    evs.sort {
      if $0.t != $1.t { return $0.t < $1.t }
      if $0.ord != $1.ord { return $0.ord < $1.ord }
      return $0.seq < $1.seq
    }
    var stock = 0.0
    for e in evs {
      switch e.kind {
      case "refuel": stock += e.liters
      case "usage": stock -= e.liters
      default: stock = e.measured
      }
    }
    return (stock * 100).rounded() / 100
  }
  var isLow: Bool { remaining <= threshold }

  func sortedDesc(_ rows: [Row]) -> [Row] {
    rows.sorted {
      let a = $0["time"]?.s ?? "", b = $1["time"]?.s ?? ""
      if a != b { return a > b }
      return ($0["updatedAt"]?.n ?? 0) > ($1["updatedAt"]?.n ?? 0)
    }
  }

  // MARK: - 写入（调用方已做确认弹窗；duplicate 不重发）
  func addUsage(plate: String, name: String, category: String, km: Double?, hours: Double?,
                liters: Double, date: Date, handler: String, purpose: String, note: String) async -> Bool {
    var body: [String: JSONValue] = [
      "liters": .num(liters), "operator": .str(operatorName), "time": .str(dayString(date)),
    ]
    let p = plate.trimmingCharacters(in: .whitespaces).uppercased()
    let n = name.trimmingCharacters(in: .whitespaces)
    if !p.isEmpty { body["plate"] = .str(p) }
    if !n.isEmpty { body["name"] = .str(n) }
    if !category.isEmpty { body["category"] = .str(category) }
    if let km { body["km"] = .num(km) }
    if let hours { body["hours"] = .num(hours) }
    if !handler.isEmpty { body["handler"] = .str(handler) }
    if !purpose.isEmpty { body["purpose"] = .str(purpose) }
    if !note.isEmpty { body["note"] = .str(note) }
    return await postWrite("/admin/usage", body: body, label: "用油")
  }

  func addRefuel(liters: Double, date: Date, supplier: String, note: String,
                 bol: String = "",
                 meterBefore: Double?, meterAfter: Double?) async -> Bool {
    var body: [String: JSONValue] = [
      "liters": .num(liters), "operator": .str(operatorName), "time": .str(dayString(date)),
    ]
    if !supplier.isEmpty { body["supplier"] = .str(supplier) }
    if !bol.isEmpty { body["bol"] = .str(bol) }
    if !note.isEmpty { body["note"] = .str(note) }
    if let meterBefore { body["meterBefore"] = .num(meterBefore) }
    if let meterAfter { body["meterAfter"] = .num(meterAfter) }
    return await postWrite("/admin/refuel", body: body, label: "进油")
  }

  private func postWrite(_ path: String, body: [String: JSONValue], label: String) async -> Bool {
    guard !busy else { return false }
    busy = true; defer { busy = false }
    do {
      let j = try await request(path, method: "POST", body: .obj(body))
      if j["duplicate"]?.isTrue == true {
        msg = "这笔\(label)已记过（duplicate），没有重复记"
      } else {
        msg = "\(label)已记入云端"
      }
      busy = false
      await refresh()
      return true
    } catch let e as ApiError {
      msg = e.text; return false
    } catch {
      msg = "写入失败：网络异常，未确认是否记入，请先刷新核对再决定是否重填"
      return false
    }
  }
}

enum Keychain {
  static let service = "gs.vi.fuel"
  static let account = "admin-key"
  static func save(_ v: String) {
    delete()
    let q: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecValueData as String: Data(v.utf8),
      kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
    ]
    SecItemAdd(q as CFDictionary, nil)
  }
  static func load() -> String? {
    let q: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var out: AnyObject?
    guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
          let d = out as? Data else { return nil }
    return String(data: d, encoding: .utf8)
  }
  static func delete() {
    let q: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]
    SecItemDelete(q as CFDictionary)
  }
}
