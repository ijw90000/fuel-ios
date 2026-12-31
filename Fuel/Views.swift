import SwiftUI
import UIKit

// 大明油管家 iOS：界面按安卓版（H5 v1.0.1）对齐
// 五页签 首页/加油/用油/设备/设置；顶栏深蓝 #1f4e79；背景 #f2f4f7；白卡圆角12 边 #d9dee5
// 写接口只有用油/进油（Store.addUsage/addRefuel）；盘点校准、新增设备无写接口，只做提示不假装提交

let CATEGORIES = ["挖掘机", "装载机", "推土机", "平地机", "压路机", "摊铺机", "自卸车", "大货车",
  "洒水车", "油罐车", "混凝土搅拌车", "混凝土泵车", "汽车吊", "叉车", "皮卡车", "客车",
  "发电机", "空压机", "水泵", "电焊机", "夯机", "照明灯车", "其他"]

extension Color {
  static let fuelBlue = Color(red: 31 / 255, green: 78 / 255, blue: 121 / 255)      // #1f4e79
  static let fuelBg = Color(red: 242 / 255, green: 244 / 255, blue: 247 / 255)       // #f2f4f7
  static let fuelBorder = Color(red: 217 / 255, green: 222 / 255, blue: 229 / 255)   // #d9dee5
  static let fuelRed = Color(red: 192 / 255, green: 57 / 255, blue: 43 / 255)        // #c0392b
  static let fuelSub = Color(red: 85 / 255, green: 95 / 255, blue: 107 / 255)        // #555f6b
  static let fuelSync = Color(red: 215 / 255, green: 230 / 255, blue: 245 / 255)     // #d7e6f5
  static let fuelBarBg = Color(red: 228 / 255, green: 233 / 255, blue: 239 / 255)    // #e4e9ef
  static let fuelNoteBg = Color(red: 255 / 255, green: 247 / 255, blue: 224 / 255)   // #fff7e0
  static let fuelNoteTx = Color(red: 122 / 255, green: 91 / 255, blue: 0)            // #7a5b00
}

enum SheetKind: String, Identifiable {
  case usage, refuel, adjust, addEquip
  var id: String { rawValue }
}

struct RootView: View {
  @EnvironmentObject var store: Store
  var body: some View {
    TabView {
      HomeView().tabItem { Label("首页", systemImage: "house.fill") }
      RefuelsView().tabItem { Label("加油", systemImage: "fuelpump.fill") }
      UsagesView().tabItem { Label("用油", systemImage: "drop.fill") }
      EquipsView().tabItem { Label("设备", systemImage: "car.fill") }
      SettingsView().tabItem { Label("设置", systemImage: "gearshape.fill") }
    }
    .tint(.fuelBlue)
    .task { if store.hasKey && store.lastRefresh == nil { await store.refresh() } }
  }
}

// MARK: - 通用组件（照安卓 styles.css）

struct TopBar: View {
  @EnvironmentObject var store: Store
  var syncText: String {
    if store.busy { return "同步中…" }
    if !store.hasKey { return "本地模式" }
    if let t = store.lastRefresh {
      return "已同步 " + t.formatted(date: .omitted, time: .shortened)
    }
    return "云端已连接"
  }
  var body: some View {
    HStack(alignment: .center, spacing: 10) {
      Text("⛽ 大明油管家").font(.system(size: 20, weight: .bold)).foregroundColor(.white)
      Spacer()
      Text(syncText).font(.system(size: 13)).foregroundColor(.fuelSync)
        .multilineTextAlignment(.trailing)
    }
    .padding(.horizontal, 16).padding(.vertical, 12)
    .frame(maxWidth: .infinity)
    .background(Color.fuelBlue)
  }
}

struct Page<Content: View>: View {
  @EnvironmentObject var store: Store
  let content: Content
  init(@ViewBuilder content: () -> Content) { self.content = content() }
  var body: some View {
    VStack(spacing: 0) {
      TopBar()
      ScrollView {
        VStack(spacing: 14) {
          content
          FooterView()
        }
        .padding(12)
      }
      .refreshable { await store.refresh() }
    }
    .background(Color.fuelBg.ignoresSafeArea())
  }
}

struct FooterView: View {
  @State var copied = false
  var body: some View {
    VStack(spacing: 6) {
      HStack(spacing: 8) {
        Link("🧭 大明产品导航", destination: URL(string: "https://dh.vi.gs")!)
          .font(.system(size: 14, weight: .semibold)).foregroundColor(.fuelBlue)
        Text("|").foregroundColor(.fuelBorder)
        Button(copied ? "💬 微信：nftscj（已复制）" : "💬 微信：nftscj（点按复制）") {
          UIPasteboard.general.string = "nftscj"
          copied = true
        }
        .font(.system(size: 14, weight: .semibold)).foregroundColor(.fuelBlue)
      }
      Text("大明油管家 v1.0.1").font(.system(size: 13)).foregroundColor(.fuelSub)
    }
    .padding(.vertical, 10)
    .frame(maxWidth: .infinity)
  }
}

struct Card<Content: View>: View {
  let title: String?
  let content: Content
  init(title: String? = nil, @ViewBuilder content: () -> Content) {
    self.title = title
    self.content = content()
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      if let title {
        Text(title).font(.system(size: 18, weight: .bold))
      }
      content
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(16)
    .background(Color.white)
    .cornerRadius(12)
    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.fuelBorder, lineWidth: 1))
  }
}

struct PrimaryButton: View {
  let title: String
  var disabled = false
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      Text(title).font(.system(size: 17, weight: .semibold))
        .frame(maxWidth: .infinity).frame(height: 52)
        .background(Color.fuelBlue).foregroundColor(.white)
        .cornerRadius(10)
    }
    .disabled(disabled).opacity(disabled ? 0.5 : 1)
  }
}

struct SecondaryButton: View {
  let title: String
  var disabled = false
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      Text(title).font(.system(size: 17, weight: .semibold))
        .frame(maxWidth: .infinity).frame(height: 52)
        .background(Color.white).foregroundColor(.fuelBlue)
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.fuelBlue, lineWidth: 2))
    }
    .disabled(disabled).opacity(disabled ? 0.5 : 1)
  }
}

struct MsgBar: View {
  @EnvironmentObject var store: Store
  var body: some View {
    if !store.msg.isEmpty {
      Text(store.msg).font(.footnote).foregroundColor(.fuelSub)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}

struct RecordRow: View {
  let title: String
  let sub: String
  var note: String = ""
  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(title).font(.system(size: 17, weight: .bold))
      if !sub.isEmpty {
        Text(sub).font(.system(size: 14)).foregroundColor(.fuelSub)
      }
      if !note.isEmpty {
        Text("备注：" + note).font(.system(size: 14)).foregroundColor(.fuelSub)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct ItemCard<Content: View>: View {
  let content: Content
  init(@ViewBuilder content: () -> Content) { self.content = content() }
  var body: some View {
    content
      .padding(.horizontal, 14).padding(.vertical, 12)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(Color.white)
      .cornerRadius(10)
      .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.fuelBorder, lineWidth: 1))
  }
}

struct EmptyText: View {
  let text: String
  var body: some View {
    Text(text).foregroundColor(.fuelSub)
      .frame(maxWidth: .infinity).padding(.vertical, 18)
  }
}

struct NoteBox: View {
  let text: String
  var body: some View {
    Text(text).foregroundColor(.fuelNoteTx)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, 12).padding(.vertical, 10)
      .background(Color.fuelNoteBg).cornerRadius(8)
      .overlay(RoundedRectangle(cornerRadius: 8)
        .stroke(Color(red: 236 / 255, green: 210 / 255, blue: 122 / 255), lineWidth: 1))
  }
}

struct ViewHead: View {
  let title: String
  let buttonTitle: String
  let action: () -> Void
  var body: some View {
    HStack(spacing: 10) {
      Text(title).font(.system(size: 21, weight: .heavy))
      Spacer()
      Button(action: action) {
        Text(buttonTitle).font(.system(size: 17, weight: .semibold))
          .padding(.horizontal, 18).frame(height: 52)
          .background(Color.fuelBlue).foregroundColor(.white)
          .cornerRadius(10)
      }
    }
    .padding(.vertical, 4)
  }
}

// 记录副行（与安卓 renderUsages / renderRefuels 口径一致，另保留 AI代录 标注）
func usageSub(_ u: Row) -> String {
  var parts = [fmtTime(u["time"]?.s ?? "")]
  if let c = u["category"]?.s, !c.isEmpty { parts.append(c) }
  if let p = u["plate"]?.s, !p.isEmpty { parts.append(p) }
  if let km = u["km"]?.n { parts.append("\(fmtL(km)) km") }
  if let h = u["hours"]?.n { parts.append("\(fmtL(h)) 小时") }
  if let pu = u["purpose"]?.s, !pu.isEmpty { parts.append(pu) }
  if let op = u["sourceOperator"]?.s, !op.isEmpty { parts.append("AI代录：" + op) }
  return parts.filter { !$0.isEmpty }.joined(separator: " · ")
}

func refuelSub(_ r: Row) -> String {
  var parts = [fmtTime(r["time"]?.s ?? "")]
  let bol = r["bol"]?.s ?? ""
  parts.append("BOL " + (bol.isEmpty ? "—" : bol))
  if let b = r["meterBefore"]?.n, let a = r["meterAfter"]?.n {
    parts.append("油表 \(fmtL(b)) → \(fmtL(a))")
  }
  if let op = r["sourceOperator"]?.s, !op.isEmpty { parts.append("AI代录：" + op) }
  return parts.filter { !$0.isEmpty }.joined(separator: " · ")
}

func formSheet(_ kind: SheetKind) -> AnyView {
  switch kind {
  case .usage: return AnyView(UsageFormView())
  case .refuel: return AnyView(RefuelFormView())
  case .adjust: return AnyView(AdjustFormView())
  case .addEquip: return AnyView(AddEquipInfoView())
  }
}

// MARK: - 首页

struct HomeView: View {
  @EnvironmentObject var store: Store
  @State var sheet: SheetKind? = nil
  var body: some View {
    Page {
      Card {
        Text("CRCEG 1号罐 · 容量 \(fmtL(store.tankCapacity)) L")
          .font(.system(size: 16)).foregroundColor(.fuelSub)
        HStack(alignment: .firstTextBaseline, spacing: 4) {
          Text(store.hasKey ? fmtL(store.remaining) : "—")
            .font(.system(size: 44, weight: .heavy)).foregroundColor(.fuelBlue)
          Text("L").font(.system(size: 20)).foregroundColor(.fuelSub)
        }
        GeometryReader { geo in
          ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 7).fill(Color.fuelBarBg)
            RoundedRectangle(cornerRadius: 7)
              .fill(store.isLow && store.hasKey ? Color.fuelRed : Color.fuelBlue)
              .frame(width: geo.size.width * CGFloat(max(0, min(1, store.remaining / store.tankCapacity))))
          }
        }
        .frame(height: 14)
        if store.hasKey && store.isLow {
          Text("⚠ 低油预警：当前剩余 \(fmtL(store.remaining)) L，已不高于提醒值 \(fmtL(store.threshold)) L，请尽快安排送油！")
            .font(.system(size: 19, weight: .heavy)).foregroundColor(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 14)
            .background(Color.fuelRed).cornerRadius(8)
            .overlay(RoundedRectangle(cornerRadius: 8)
              .stroke(Color(red: 146 / 255, green: 43 / 255, blue: 33 / 255), lineWidth: 2))
        }
        if store.hasKey && store.adjusts.isEmpty {
          NoteBox(text: "尚无盘点校准记录，请做一次「盘点校准」对齐实际存量。")
        }
        if !store.hasKey {
          NoteBox(text: "还没填管理员密钥：到「设置」页输入后才能看云端数据。")
        }
        HStack(spacing: 10) {
          PrimaryButton(title: "＋ 记一笔用油") { sheet = .usage }
          SecondaryButton(title: "＋ 油罐加油") { sheet = .refuel }
        }
        HStack(spacing: 10) {
          SecondaryButton(title: "盘点校准") { sheet = .adjust }
          SecondaryButton(title: store.busy ? "同步中…" : "立即同步",
                          disabled: store.busy || !store.hasKey) {
            Task { await store.refresh() }
          }
        }
        MsgBar()
      }

      Card(title: "最近记录") {
        let recent = recentRows()
        if recent.isEmpty {
          EmptyText(text: store.hasKey ? "暂无记录" : "填密钥刷新后显示")
        }
        ForEach(Array(recent.enumerated()), id: \.offset) { idx, item in
          RecordRow(title: item.0, sub: item.1, note: item.2)
          if idx < recent.count - 1 { Divider() }
        }
      }

      Card(title: "盘点校准记录") {
        let list = store.sortedDesc(store.adjusts)
        if list.isEmpty {
          EmptyText(text: "暂无校准记录")
        }
        ForEach(Array(list.enumerated()), id: \.offset) { idx, a in
          RecordRow(
            title: "实测 \(fmtL(a["measured"]?.n ?? 0)) L",
            sub: fmtTime(a["time"]?.s ?? "") + " · 系统 \(fmtL(a["system"]?.n ?? 0)) L · 差异 \(fmtL(a["delta"]?.n ?? 0)) L",
            note: a["note"]?.s ?? "")
          if idx < list.count - 1 { Divider() }
        }
      }
    }
    .sheet(item: $sheet) { kind in formSheet(kind) }
  }

  // 安卓口径：加油+用油混合按时间倒序取前 8
  func recentRows() -> [(String, String, String)] {
    var rows: [(String, String, String, String)] = []
    for r in store.refuels {
      let bol = r["bol"]?.s ?? ""
      rows.append((r["time"]?.s ?? "",
                   "[加油] \(r["supplier"]?.s ?? "") 加油 \(fmtL(r["liters"]?.n ?? 0)) L",
                   fmtTime(r["time"]?.s ?? "") + " · BOL " + (bol.isEmpty ? "—" : bol),
                   r["note"]?.s ?? ""))
    }
    for u in store.usages {
      var sub = fmtTime(u["time"]?.s ?? "")
      let tail = [u["plate"]?.s ?? "", u["purpose"]?.s ?? ""].filter { !$0.isEmpty }
      if !tail.isEmpty { sub += " · " + tail.joined(separator: " ") }
      rows.append((u["time"]?.s ?? "",
                   "[用油] \(u["equipName"]?.s ?? "") 用油 \(fmtL(u["liters"]?.n ?? 0)) L",
                   sub, u["note"]?.s ?? ""))
    }
    return rows.sorted { $0.0 > $1.0 }.prefix(8).map { ($0.1, $0.2, $0.3) }
  }
}

// MARK: - 加油页

struct RefuelsView: View {
  @EnvironmentObject var store: Store
  @State var sheet: SheetKind? = nil
  var body: some View {
    Page {
      ViewHead(title: "油罐加油记录", buttonTitle: "＋ 新增") { sheet = .refuel }
      MsgBar()
      let list = store.sortedDesc(store.refuels)
      if list.isEmpty {
        EmptyText(text: store.hasKey ? "暂无加油记录" : "先到设置页填管理员密钥")
      }
      ForEach(Array(list.enumerated()), id: \.offset) { _, r in
        ItemCard {
          RecordRow(
            title: "\((r["supplier"]?.s ?? "").isEmpty ? "供应商未填" : r["supplier"]?.s ?? "") · \(fmtL(r["liters"]?.n ?? 0)) L",
            sub: refuelSub(r), note: r["note"]?.s ?? "")
        }
      }
    }
    .sheet(item: $sheet) { kind in formSheet(kind) }
  }
}

// MARK: - 用油页

struct UsagesView: View {
  @EnvironmentObject var store: Store
  @State var sheet: SheetKind? = nil
  @State var query = ""
  var filtered: [Row] {
    let q = query.trimmingCharacters(in: .whitespaces).lowercased()
    let all = store.sortedDesc(store.usages)
    if q.isEmpty { return all }
    return all.filter {
      ($0["equipName"]?.s ?? "").lowercased().contains(q) ||
      ($0["plate"]?.s ?? "").lowercased().contains(q)
    }
  }
  var body: some View {
    Page {
      ViewHead(title: "设备用油记录", buttonTitle: "＋ 新增") { sheet = .usage }
      HStack(spacing: 8) {
        Image(systemName: "magnifyingglass").foregroundColor(.fuelSub)
        TextField("搜设备名称 / 车牌…", text: $query)
          .autocorrectionDisabled().textInputAutocapitalization(.never)
        if !query.isEmpty {
          Button { query = "" } label: {
            Image(systemName: "xmark.circle.fill").foregroundColor(.fuelSub)
          }
        }
      }
      .padding(.horizontal, 12).frame(height: 52)
      .background(Color.white).cornerRadius(10)
      .overlay(RoundedRectangle(cornerRadius: 10)
        .stroke(Color(red: 185 / 255, green: 196 / 255, blue: 209 / 255), lineWidth: 2))
      MsgBar()
      if filtered.isEmpty {
        EmptyText(text: store.hasKey ? "暂无用油记录" : "先到设置页填管理员密钥")
      }
      ForEach(Array(filtered.enumerated()), id: \.offset) { _, u in
        ItemCard {
          RecordRow(title: "\(u["equipName"]?.s ?? "") · \(fmtL(u["liters"]?.n ?? 0)) L",
                    sub: usageSub(u), note: u["note"]?.s ?? "")
        }
      }
    }
    .sheet(item: $sheet) { kind in formSheet(kind) }
  }
}

// MARK: - 设备页

@MainActor func equipUsages(_ store: Store, _ eq: Row) -> [Row] {
  let eqId = eq["id"]?.s ?? ""
  let name = eq["name"]?.s ?? ""
  let plate = (eq["plate"]?.s ?? "").uppercased()
  let matched = store.usages.filter { u in
    if !eqId.isEmpty && (u["equipId"]?.s ?? "") == eqId { return true }
    if !plate.isEmpty && (u["plate"]?.s ?? "").uppercased() == plate { return true }
    return !name.isEmpty && (u["equipName"]?.s ?? "") == name
  }
  return store.sortedDesc(matched)
}

struct EquipsView: View {
  @EnvironmentObject var store: Store
  @State var sheet: SheetKind? = nil
  var body: some View {
    NavigationView {
      Page {
        ViewHead(title: "设备档案", buttonTitle: "＋ 新增设备") { sheet = .addEquip }
        MsgBar()
        if store.equipments.isEmpty {
          EmptyText(text: store.hasKey
            ? "暂无设备档案（点右上角「＋ 新增设备」可提前录入，首次记用油也会自动建档）"
            : "先到设置页填管理员密钥")
        }
        ForEach(Array(store.equipments.enumerated()), id: \.offset) { _, eq in
          NavigationLink {
            EquipDetailView(eq: eq)
          } label: {
            ItemCard {
              HStack(alignment: .center, spacing: 8) {
                RecordRow(title: equipTitle(eq), sub: equipSub(eq))
                Image(systemName: "chevron.right").foregroundColor(.fuelSub)
              }
            }
          }
          .buttonStyle(.plain)
        }
      }
      .navigationBarHidden(true)
    }
    .navigationViewStyle(.stack)
    .sheet(item: $sheet) { kind in formSheet(kind) }
  }

  func equipTitle(_ eq: Row) -> String {
    let plate = eq["plate"]?.s ?? ""
    return (eq["name"]?.s ?? "") + (plate.isEmpty ? "" : "（\(plate)）")
  }

  // 安卓口径：类别 · 累计 · 近30天（另初始公里/小时、最近时间）
  func equipSub(_ eq: Row) -> String {
    let rows = equipUsages(store, eq)
    let total = rows.reduce(0) { $0 + ($1["liters"]?.n ?? 0) }
    let cutoff = dayString(Date().addingTimeInterval(-30 * 24 * 3600))
    let last30 = rows.filter { String(($0["time"]?.s ?? "").prefix(10)) >= cutoff }
      .reduce(0) { $0 + ($1["liters"]?.n ?? 0) }
    var parts: [String] = []
    if let c = eq["category"]?.s, !c.isEmpty { parts.append(c) }
    parts.append("累计 \(fmtL(total)) L")
    parts.append("近30天 \(fmtL(last30)) L")
    if let ik = eq["initialKm"]?.n { parts.append("初始公里 \(fmtL(ik))") }
    if let ih = eq["initialHours"]?.n { parts.append("初始小时 \(fmtL(ih))") }
    if let last = rows.first { parts.append("最近 " + fmtTime(last["time"]?.s ?? "")) }
    return parts.joined(separator: " · ")
  }
}

struct EquipDetailView: View {
  @EnvironmentObject var store: Store
  let eq: Row
  var body: some View {
    let rows = equipUsages(store, eq)
    let total = rows.reduce(0) { $0 + ($1["liters"]?.n ?? 0) }
    ScrollView {
      VStack(spacing: 14) {
        Card {
          RecordRow(
            title: (eq["name"]?.s ?? "") + ((eq["plate"]?.s ?? "").isEmpty ? "" : "（\(eq["plate"]?.s ?? "")）"),
            sub: [eq["category"]?.s ?? "", "累计用油 \(fmtL(total)) L", "共 \(rows.count) 笔"]
              .filter { !$0.isEmpty }.joined(separator: " · "),
            note: eq["note"]?.s ?? "")
        }
        Card(title: "该设备用油记录") {
          if rows.isEmpty { EmptyText(text: "暂无用油记录") }
          ForEach(Array(rows.enumerated()), id: \.offset) { idx, u in
            RecordRow(title: "\(u["equipName"]?.s ?? "") · \(fmtL(u["liters"]?.n ?? 0)) L",
                      sub: usageSub(u), note: u["note"]?.s ?? "")
            if idx < rows.count - 1 { Divider() }
          }
        }
        FooterView()
      }
      .padding(12)
    }
    .background(Color.fuelBg.ignoresSafeArea())
    .navigationTitle(eq["name"]?.s ?? "设备")
    .navigationBarTitleDisplayMode(.inline)
  }
}

// MARK: - 表单（sheet，复用 Store 写接口）

struct SheetHead: View {
  let title: String
  @Environment(\.dismiss) var dismiss
  var body: some View {
    HStack {
      Text(title).font(.system(size: 20, weight: .heavy))
      Spacer()
      Button("✕ 关闭") { dismiss() }
        .font(.system(size: 15, weight: .semibold)).foregroundColor(.fuelBlue)
        .padding(.horizontal, 12).frame(height: 40)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.fuelBlue, lineWidth: 2))
    }
  }
}

struct UsageFormView: View {
  @EnvironmentObject var store: Store
  @Environment(\.dismiss) var dismiss
  @State var plate = ""
  @State var name = ""
  @State var category = "其他"
  @State var readingKind = 0
  @State var reading = ""
  @State var liters = ""
  @State var date = Date()
  @State var handler = ""
  @State var purpose = ""
  @State var note = ""
  @State var equipQuery = ""
  @State var showConfirm = false

  var litersVal: Double? { Double(liters.trimmingCharacters(in: .whitespaces)) }
  var readingVal: Double? { reading.isEmpty ? nil : Double(reading.trimmingCharacters(in: .whitespaces)) }
  var canSubmit: Bool {
    store.hasKey && !store.busy && (litersVal ?? 0) > 0 &&
      (!plate.trimmingCharacters(in: .whitespaces).isEmpty || !name.trimmingCharacters(in: .whitespaces).isEmpty) &&
      (reading.isEmpty || readingVal != nil)
  }
  var suggestions: [Row] {
    let q = equipQuery.trimmingCharacters(in: .whitespaces).lowercased()
    if q.isEmpty { return [] }
    return store.equipments.filter {
      ($0["name"]?.s ?? "").lowercased().contains(q) || ($0["plate"]?.s ?? "").lowercased().contains(q)
    }.prefix(8).map { $0 }
  }

  var body: some View {
    VStack(spacing: 0) {
      SheetHead(title: "新增用油").padding(16)
      Form {
        Section("设备（车牌与设备名至少填一个）") {
          TextField("搜已有设备（输 1 个字点选，自动带车牌/类别）", text: $equipQuery)
            .autocorrectionDisabled()
          ForEach(Array(suggestions.enumerated()), id: \.offset) { _, eq in
            Button {
              plate = eq["plate"]?.s ?? ""
              name = eq["name"]?.s ?? ""
              if let c = eq["category"]?.s, CATEGORIES.contains(c) { category = c }
              equipQuery = ""
            } label: {
              Text("\(eq["name"]?.s ?? "")\((eq["plate"]?.s ?? "").isEmpty ? "" : "（\(eq["plate"]?.s ?? "")）") · \(eq["category"]?.s ?? "")")
            }
          }
          TextField("设备名称", text: $name)
          Picker("设备类别", selection: $category) {
            ForEach(CATEGORIES, id: \.self) { Text($0).tag($0) }
          }
          TextField("车牌号（如 WAJ096，无车牌可空）", text: $plate)
            .autocorrectionDisabled().textInputAutocapitalization(.characters)
        }
        Section("读数与升数") {
          Picker("读数类型", selection: $readingKind) {
            Text("公里数").tag(0)
            Text("工作小时").tag(1)
          }
          .pickerStyle(.segmented)
          TextField(readingKind == 0 ? "公里数（车辆填，可空）" : "工作小时（非车辆设备可填）", text: $reading)
            .keyboardType(.decimalPad)
          TextField("用油升数（L，必填）", text: $liters)
            .keyboardType(.decimalPad)
          DatePicker("时间", selection: $date, displayedComponents: .date)
        }
        Section("其他（可空）") {
          TextField("领用人 / 驾驶人", text: $handler)
          TextField("用途 / 作业区", text: $purpose)
          TextField("备注", text: $note)
          Text("记录人 operator：\(store.operatorName)（固定）").font(.footnote).foregroundColor(.fuelSub)
        }
        Section {
          PrimaryButton(title: "核对后保存", disabled: !canSubmit) { showConfirm = true }
            .listRowInsets(EdgeInsets())
          if !store.hasKey { Text("先到设置页填管理员密钥").font(.footnote).foregroundColor(.orange) }
          MsgBar()
        }
      }
    }
    .background(Color.fuelBg.ignoresSafeArea())
    .confirmationDialog("写入前请核对", isPresented: $showConfirm, titleVisibility: .visible) {
      Button("确认无误，记入云端") {
        Task {
          let ok = await store.addUsage(
            plate: plate, name: name, category: category,
            km: readingKind == 0 ? readingVal : nil,
            hours: readingKind == 1 ? readingVal : nil,
            liters: litersVal ?? 0, date: date, handler: handler, purpose: purpose, note: note)
          if ok { dismiss() }
        }
      }
      Button("再改改", role: .cancel) {}
    } message: {
      Text(confirmText)
    }
  }
  var confirmText: String {
    let who = plate.trimmingCharacters(in: .whitespaces).isEmpty
      ? "设备：\(name)" : "车牌：\(plate.uppercased())\(name.isEmpty ? "" : "（\(name)）")"
    let read = reading.isEmpty ? "读数：未填" : "\(readingKind == 0 ? "公里数" : "工作小时")：\(reading)"
    return "\(who)\n类别：\(category)\n\(read)\n升数：\(liters) L\n日期：\(dayString(date))\n记录人：\(store.operatorName)"
  }
}

struct RefuelFormView: View {
  @EnvironmentObject var store: Store
  @Environment(\.dismiss) var dismiss
  @State var liters = ""
  @State var supplier = ""
  @State var date = Date()
  @State var meterBefore = ""
  @State var meterAfter = ""
  @State var note = ""
  @State var showConfirm = false

  var litersVal: Double? { Double(liters.trimmingCharacters(in: .whitespaces)) }
  var canSubmit: Bool { store.hasKey && !store.busy && (litersVal ?? 0) > 0 }

  var body: some View {
    VStack(spacing: 0) {
      SheetHead(title: "油罐加油").padding(16)
      Form {
        Section("加油") {
          DatePicker("时间", selection: $date, displayedComponents: .date)
          TextField("供应商（如 PUMA）", text: $supplier)
          TextField("加油升数（L，必填，按送货单填）", text: $liters)
            .keyboardType(.decimalPad)
        }
        Section("油表码（可空）") {
          TextField("加油前油表码（无读数填 0）", text: $meterBefore).keyboardType(.decimalPad)
          TextField("加油后油表码", text: $meterAfter).keyboardType(.decimalPad)
          TextField("备注", text: $note)
          Text("记录人 operator：\(store.operatorName)（固定）").font(.footnote).foregroundColor(.fuelSub)
        }
        Section {
          PrimaryButton(title: "核对后保存", disabled: !canSubmit) { showConfirm = true }
            .listRowInsets(EdgeInsets())
          if !store.hasKey { Text("先到设置页填管理员密钥").font(.footnote).foregroundColor(.orange) }
          MsgBar()
        }
      }
    }
    .background(Color.fuelBg.ignoresSafeArea())
    .confirmationDialog("写入前请核对", isPresented: $showConfirm, titleVisibility: .visible) {
      Button("确认无误，记入云端") {
        Task {
          let ok = await store.addRefuel(
            liters: litersVal ?? 0, date: date, supplier: supplier, note: note,
            meterBefore: meterBefore.isEmpty ? nil : Double(meterBefore),
            meterAfter: meterAfter.isEmpty ? nil : Double(meterAfter))
          if ok { dismiss() }
        }
      }
      Button("再改改", role: .cancel) {}
    } message: {
      Text("加油升数：\(liters) L\n供应商：\(supplier.isEmpty ? "未填" : supplier)\n日期：\(dayString(date))\n记录人：\(store.operatorName)\n记完剩余约 \(fmtL(store.remaining + (litersVal ?? 0))) L")
    }
  }
}

// 盘点校准：Store 无 adjust 写接口（云端只有 /admin/usage、/admin/refuel 两个写端点），
// 这里只算差异并如实说明，不编造接口、不假装提交
struct AdjustFormView: View {
  @EnvironmentObject var store: Store
  @Environment(\.dismiss) var dismiss
  @State var date = Date()
  @State var measured = ""
  @State var note = ""
  var measuredVal: Double? { Double(measured.trimmingCharacters(in: .whitespaces)) }

  var body: some View {
    VStack(spacing: 0) {
      SheetHead(title: "盘点校准").padding(16)
      Form {
        Section {
          NoteBox(text: "iOS 版暂无盘点校准提交接口：下面先算好差异，校准请在安卓版或网页版提交，提交后回首页点「立即同步」即可看到。")
            .listRowInsets(EdgeInsets())
        }
        Section("校准") {
          DatePicker("时间", selection: $date, displayedComponents: .date)
          TextField("实测存量（L）", text: $measured).keyboardType(.decimalPad)
          HStack {
            Text("系统计算存量（L，自动）")
            Spacer()
            Text(store.hasKey ? fmtL(store.remaining) : "—").foregroundColor(.fuelSub)
          }
          HStack {
            Text("差异（L，自动 = 实测 − 系统）")
            Spacer()
            if let m = measuredVal, store.hasKey {
              Text(fmtL(m - store.remaining))
                .foregroundColor(m - store.remaining == 0 ? .fuelSub : .fuelRed)
                .font(.body.bold())
            } else {
              Text("—").foregroundColor(.fuelSub)
            }
          }
          TextField("备注（如 首次盘点校准）", text: $note)
        }
        Section {
          SecondaryButton(title: "知道了，关闭") { dismiss() }
            .listRowInsets(EdgeInsets())
          MsgBar()
        }
      }
    }
    .background(Color.fuelBg.ignoresSafeArea())
  }
}

// 新增设备：Store 无设备写接口，只做说明
struct AddEquipInfoView: View {
  @Environment(\.dismiss) var dismiss
  var body: some View {
    VStack(spacing: 0) {
      SheetHead(title: "新增设备").padding(16)
      ScrollView {
        VStack(spacing: 14) {
          Card {
            NoteBox(text: "iOS 版暂无新增设备写接口，不能在这里把新设备写进云端。")
            Text("两个办法：\n1. 在安卓版或网页版「设备」页点「＋ 新增设备」提前录入，录完回 iOS 点「立即同步」就能看到；\n2. 直接记一笔该设备的用油（首页「＋ 记一笔用油」填设备名/车牌），首次记用油会自动建档。")
              .font(.system(size: 16))
            SecondaryButton(title: "知道了，关闭") { dismiss() }
          }
        }
        .padding(12)
      }
    }
    .background(Color.fuelBg.ignoresSafeArea())
  }
}

// MARK: - 设置页（卡片顺序照安卓）

struct ShareItem: Identifiable {
  let id = UUID()
  let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
  let url: URL
  func makeUIViewController(context: Context) -> UIActivityViewController {
    UIActivityViewController(activityItems: [url], applicationActivities: nil)
  }
  func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

func csvEscape(_ s: String) -> String {
  if s.contains(",") || s.contains("\"") || s.contains("\n") {
    return "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
  }
  return s
}

func csvLine(_ cols: [String]) -> String { cols.map(csvEscape).joined(separator: ",") }

func numStr(_ v: Double?) -> String {
  guard let v else { return "" }
  return String(format: "%g", v)
}

struct SettingsView: View {
  @EnvironmentObject var store: Store
  @State var keyInput = ""
  @State var thresholdInput = ""
  @State var exportEquipName = ""
  @State var shareItem: ShareItem? = nil
  @State var copiedWechat = false

  var body: some View {
    Page {
      // 云同步（安卓为同步口令+服务地址；iOS 走管理员密钥 x-admin-key，与同步口令不是同一把）
      Card(title: "云同步") {
        Text("管理员密钥（输入一次，本机 Keychain 保存）")
          .font(.system(size: 15, weight: .semibold))
        Text(store.hasKey ? "状态：已保存" : "状态：未保存")
          .foregroundColor(store.hasKey ? .green : .orange)
        SecureField("请输入管理员密钥", text: $keyInput)
          .autocorrectionDisabled().textInputAutocapitalization(.never)
          .padding(.horizontal, 12).frame(height: 52)
          .background(Color.white).cornerRadius(10)
          .overlay(RoundedRectangle(cornerRadius: 10)
            .stroke(Color(red: 185 / 255, green: 196 / 255, blue: 209 / 255), lineWidth: 2))
        HStack(spacing: 10) {
          PrimaryButton(title: store.hasKey ? "验证并更新" : "保存设置",
                        disabled: store.busy || keyInput.isEmpty) {
            Task { if await store.verifyAndSaveKey(keyInput) { keyInput = "" } }
          }
          SecondaryButton(title: store.busy ? "同步中…" : "立即同步",
                          disabled: store.busy || !store.hasKey) {
            Task { await store.refresh() }
          }
        }
        if store.hasKey {
          Button("清除密钥", role: .destructive) { store.clearKey() }
        }
        Text("服务地址：\(store.base)\n注意：iOS 版用管理员密钥（x-admin-key），与安卓同步口令不是同一把；密钥只存本机 Keychain，不写进源码。")
          .font(.system(size: 14)).foregroundColor(.fuelSub)
        MsgBar()
      }

      // 剩余量提醒
      Card(title: "剩余量提醒") {
        Text("剩余油量提醒值（升）——剩余 ≤ 此值时首页红底大字横幅提醒")
          .font(.system(size: 15, weight: .semibold))
        TextField("提醒值 L", text: $thresholdInput)
          .keyboardType(.decimalPad)
          .padding(.horizontal, 12).frame(height: 52)
          .background(Color.white).cornerRadius(10)
          .overlay(RoundedRectangle(cornerRadius: 10)
            .stroke(Color(red: 185 / 255, green: 196 / 255, blue: 209 / 255), lineWidth: 2))
        SecondaryButton(title: "保存提醒值") {
          if let v = Double(thresholdInput) {
            store.setThreshold(v)
            store.msg = "提醒值已保存（只存本机，iOS 版暂不上报云端）"
          } else {
            store.msg = "提醒值要填数字"
          }
        }
        Text("当前提醒值 \(fmtL(store.threshold)) L（服务端缺省 5000 L）。")
          .font(.system(size: 14)).foregroundColor(.fuelSub)
      }

      // 邮件云备份：iOS 无接口，保留位置如实注明
      Card(title: "邮件云备份") {
        NoteBox(text: "iOS 版暂未接通邮件云备份。备份请在安卓版或网页版操作；云端数据本身已在同步服务上，iOS 点「立即同步」即可拉取最新。")
      }

      // 导出台账：iOS 用现有数据生成 CSV 分享（安卓为 xlsx）
      Card(title: "导出台账") {
        Text("iOS 版导出为 CSV（安卓版为 xlsx），用当前已同步数据生成，可分享到微信/文件/邮件。导出前建议先点「立即同步」。")
          .font(.system(size: 14)).foregroundColor(.fuelSub)
        PrimaryButton(title: "导出全量燃油台账 .csv", disabled: !store.hasKey) {
          exportAll()
        }
        Text("单台设备导出：点选已建档设备")
          .font(.system(size: 15, weight: .semibold))
        Picker("设备", selection: $exportEquipName) {
          Text("请选择设备").tag("")
          ForEach(Array(store.equipments.enumerated()), id: \.offset) { _, eq in
            Text((eq["name"]?.s ?? "") + ((eq["plate"]?.s ?? "").isEmpty ? "" : "（\(eq["plate"]?.s ?? "")）"))
              .tag(eq["name"]?.s ?? "")
          }
        }
        .pickerStyle(.menu)
        SecondaryButton(title: "导出本设备台账 .csv",
                        disabled: !store.hasKey || exportEquipName.isEmpty) {
          exportDevice()
        }
      }

      // 数据备份 / 恢复：iOS 无接口，保留位置如实注明
      Card(title: "数据备份 / 恢复") {
        NoteBox(text: "iOS 版暂未接通本地备份/恢复。数据以云端同步服务为准；需要备份文件请在安卓版或网页版导出，或用上方「导出台账」留一份 CSV。")
      }

      // 关于
      Card(title: "关于") {
        Text("当前版本：大明油管家 v1.0.1 · 燃油单独台账，不进仓库主台账。")
          .font(.system(size: 14)).foregroundColor(.fuelSub)
        HStack(spacing: 10) {
          Link(destination: URL(string: "https://dh.vi.gs")!) {
            Text("🧭 大明产品导航").font(.system(size: 17, weight: .semibold))
              .frame(maxWidth: .infinity).frame(height: 52)
              .background(Color.white).foregroundColor(.fuelBlue)
              .cornerRadius(10)
              .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.fuelBlue, lineWidth: 2))
          }
          SecondaryButton(title: copiedWechat ? "💬 微信 nftscj 已复制" : "💬 微信：nftscj") {
            UIPasteboard.general.string = "nftscj"
            copiedWechat = true
          }
        }
      }
    }
    .onAppear {
      thresholdInput = fmtL(store.threshold).replacingOccurrences(of: ",", with: "")
    }
    .sheet(item: $shareItem) { item in ShareSheet(url: item.url) }
  }

  func writeCSV(_ name: String, _ lines: [String]) {
    let text = "\u{FEFF}" + lines.joined(separator: "\r\n") + "\r\n"
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
    do {
      try text.write(to: url, atomically: true, encoding: .utf8)
      shareItem = ShareItem(url: url)
    } catch {
      store.msg = "导出失败：\(error.localizedDescription)"
    }
  }

  func exportAll() {
    var lines: [String] = []
    lines.append(csvLine(["大明油管家全量燃油台账", "导出时间", fmtTime(dayString(Date())),
                          "当前剩余L", numStr(store.remaining)]))
    lines.append("")
    lines.append(csvLine(["用油记录"]))
    lines.append(csvLine(["时间", "设备名称", "类别", "车牌", "公里数", "工作小时", "用油升数L",
                          "领用人/驾驶人", "用途/作业区", "备注", "记录人"]))
    for u in store.sortedDesc(store.usages) {
      lines.append(csvLine([
        fmtTime(u["time"]?.s ?? ""), u["equipName"]?.s ?? "", u["category"]?.s ?? "",
        u["plate"]?.s ?? "", numStr(u["km"]?.n), numStr(u["hours"]?.n),
        numStr(u["liters"]?.n), u["handler"]?.s ?? "", u["purpose"]?.s ?? "",
        u["note"]?.s ?? "", u["sourceOperator"]?.s ?? ""]))
    }
    lines.append("")
    lines.append(csvLine(["油罐加油记录"]))
    lines.append(csvLine(["时间", "供应商", "送货单/BOL号", "油品", "加油升数L",
                          "加油前油表码", "加油后油表码", "经手人", "备注", "记录人"]))
    for r in store.sortedDesc(store.refuels) {
      lines.append(csvLine([
        fmtTime(r["time"]?.s ?? ""), r["supplier"]?.s ?? "", r["bol"]?.s ?? "",
        r["fuelType"]?.s ?? "", numStr(r["liters"]?.n), numStr(r["meterBefore"]?.n),
        numStr(r["meterAfter"]?.n), r["handler"]?.s ?? "", r["note"]?.s ?? "",
        r["sourceOperator"]?.s ?? ""]))
    }
    lines.append("")
    lines.append(csvLine(["盘点校准记录"]))
    lines.append(csvLine(["时间", "实测存量L", "系统计算存量L", "差异L", "备注"]))
    for a in store.sortedDesc(store.adjusts) {
      lines.append(csvLine([
        fmtTime(a["time"]?.s ?? ""), numStr(a["measured"]?.n), numStr(a["system"]?.n),
        numStr(a["delta"]?.n), a["note"]?.s ?? ""]))
    }
    writeCSV("大明油管家台账-\(dayString(Date())).csv", lines)
  }

  func exportDevice() {
    guard let eq = store.equipments.first(where: { ($0["name"]?.s ?? "") == exportEquipName }) else {
      store.msg = "请先选择设备"
      return
    }
    let rows = equipUsages(store, eq)
    let total = rows.reduce(0) { $0 + ($1["liters"]?.n ?? 0) }
    var lines: [String] = []
    lines.append(csvLine(["大明油管家单台设备台账", "设备", eq["name"]?.s ?? "",
                          "车牌", eq["plate"]?.s ?? "", "类别", eq["category"]?.s ?? "",
                          "累计用油L", numStr(total)]))
    lines.append(csvLine(["时间", "设备名称", "类别", "车牌", "公里数", "工作小时", "用油升数L",
                          "领用人/驾驶人", "用途/作业区", "备注", "记录人"]))
    for u in rows {
      lines.append(csvLine([
        fmtTime(u["time"]?.s ?? ""), u["equipName"]?.s ?? "", u["category"]?.s ?? "",
        u["plate"]?.s ?? "", numStr(u["km"]?.n), numStr(u["hours"]?.n),
        numStr(u["liters"]?.n), u["handler"]?.s ?? "", u["purpose"]?.s ?? "",
        u["note"]?.s ?? "", u["sourceOperator"]?.s ?? ""]))
    }
    writeCSV("大明油管家-\(exportEquipName)-台账-\(dayString(Date())).csv", lines)
  }
}
