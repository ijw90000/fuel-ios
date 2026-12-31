import SwiftUI
import UIKit
import UniformTypeIdentifiers

// 大明油管家 iOS v1.0.24：功能/布局/名字/logo 对齐安卓版 v1.0.24（照安卓截图逐页复刻）
// 五页签 首页/加油/用油/设备/设置（emoji 图标，选中金色指示）；深蓝顶栏 logo+名称+版本+同步状态
// 云端读写走 Store（剩余/记录/记用油/记进油/设备档案/同步）；无接口项如实标注，不做假按钮

let APP_VERSION = "1.0.24"

let CATEGORIES = ["挖掘机", "装载机", "推土机", "平地机", "压路机", "摊铺机", "自卸车", "大货车",
  "洒水车", "油罐车", "混凝土搅拌车", "混凝土泵车", "汽车吊", "叉车", "皮卡车", "客车",
  "发电机", "空压机", "水泵", "电焊机", "夯机", "照明灯车", "其他"]

// MARK: - 主题（皮肤/字体，设置页点选即时生效、本机保存）

struct FuelTheme {
  var primary: Color
  var primaryDark: Color
  var scale: CGFloat
}

private struct FuelThemeKey: EnvironmentKey {
  static let defaultValue = FuelTheme(
    primary: Color(red: 20 / 255, green: 69 / 255, blue: 110 / 255),
    primaryDark: Color(red: 10 / 255, green: 42 / 255, blue: 74 / 255), scale: 1)
}

extension EnvironmentValues {
  var fuelTheme: FuelTheme {
    get { self[FuelThemeKey.self] }
    set { self[FuelThemeKey.self] = newValue }
  }
}

func themeFor(skin: String, font: String) -> FuelTheme {
  let scale: CGFloat
  switch font {
  case "小": scale = 0.92
  case "大": scale = 1.12
  case "特大": scale = 1.25
  default: scale = 1.0
  }
  switch skin {
  case "翡翠绿":
    return FuelTheme(primary: Color(red: 7 / 255, green: 94 / 255, blue: 74 / 255),
                     primaryDark: Color(red: 4 / 255, green: 64 / 255, blue: 50 / 255), scale: scale)
  case "曜石暗夜":
    return FuelTheme(primary: Color(red: 32 / 255, green: 36 / 255, blue: 44 / 255),
                     primaryDark: Color(red: 12 / 255, green: 14 / 255, blue: 18 / 255), scale: scale)
  case "暖阳橙":
    return FuelTheme(primary: Color(red: 194 / 255, green: 84 / 255, blue: 18 / 255),
                     primaryDark: Color(red: 140 / 255, green: 56 / 255, blue: 10 / 255), scale: scale)
  default: // 深海蓝金
    return FuelTheme(primary: Color(red: 20 / 255, green: 69 / 255, blue: 110 / 255),
                     primaryDark: Color(red: 10 / 255, green: 42 / 255, blue: 74 / 255), scale: scale)
  }
}

extension Color {
  static let fuelGold = Color(red: 224 / 255, green: 164 / 255, blue: 24 / 255)    // #e0a418
  static let fuelBg = Color(red: 238 / 255, green: 241 / 255, blue: 245 / 255)      // #eef1f5
  static let fuelBorder = Color(red: 217 / 255, green: 222 / 255, blue: 229 / 255)  // #d9dee5
  static let fuelRed = Color(red: 192 / 255, green: 57 / 255, blue: 43 / 255)       // #c0392b
  static let fuelSub = Color(red: 85 / 255, green: 95 / 255, blue: 107 / 255)       // #555f6b
  static let fuelSync = Color(red: 215 / 255, green: 230 / 255, blue: 245 / 255)    // #d7e6f5
  static let fuelBarBg = Color(red: 222 / 255, green: 229 / 255, blue: 238 / 255)   // #dee5ee
  static let fuelNoteBg = Color(red: 253 / 255, green: 246 / 255, blue: 216 / 255)  // #fdf6d8
  static let fuelNoteTx = Color(red: 122 / 255, green: 91 / 255, blue: 0)           // #7a5b00
  static let fuelInputBorder = Color(red: 185 / 255, green: 196 / 255, blue: 209 / 255)
}

enum SheetKind: String, Identifiable {
  case usage, refuel, adjust, addEquip, dashboard
  var id: String { rawValue }
}

func formSheet(_ kind: SheetKind) -> AnyView {
  switch kind {
  case .usage: return AnyView(UsageFormView())
  case .refuel: return AnyView(RefuelFormView())
  case .adjust: return AnyView(AdjustFormView())
  case .addEquip: return AnyView(AddEquipInfoView())
  case .dashboard: return AnyView(DashboardView())
  }
}

// MARK: - 根视图（顶栏 + 五页签底栏，照安卓）

struct RootView: View {
  @EnvironmentObject var store: Store
  @AppStorage("skin") var skin = "深海蓝金"
  @AppStorage("fontSize") var fontSize = "小"
  @State var tab = 0
  let tabs: [(String, String)] = [("🏠", "首页"), ("🛢️", "加油"), ("🚜", "用油"), ("🚗", "设备"), ("⚙️", "设置")]

  var body: some View {
    VStack(spacing: 0) {
      TopBar()
      Group {
        switch tab {
        case 1: RefuelsView()
        case 2: UsagesView()
        case 3: EquipsView()
        case 4: SettingsView()
        default: HomeView()
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      tabBar
    }
    .background(Color.fuelBg.ignoresSafeArea())
    .environment(\.fuelTheme, themeFor(skin: skin, font: fontSize))
    .task { if store.hasKey && store.lastRefresh == nil { await store.refresh() } }
  }

  var tabBar: some View {
    HStack(spacing: 0) {
      ForEach(Array(tabs.enumerated()), id: \.offset) { idx, t in
        Button {
          tab = idx
        } label: {
          VStack(spacing: 2) {
            Rectangle()
              .fill(tab == idx ? Color.fuelGold : Color.clear)
              .frame(height: 3)
            Text(t.0).font(.system(size: 24))
            Text(t.1)
              .font(.system(size: 14, weight: tab == idx ? .bold : .regular))
              .foregroundColor(tab == idx
                ? themeFor(skin: skin, font: fontSize).primary : Color.fuelSub)
          }
          .frame(maxWidth: .infinity)
          .padding(.bottom, 6)
        }
        .buttonStyle(.plain)
      }
    }
    .background(Color.white.ignoresSafeArea(edges: .bottom))
    .overlay(Rectangle().fill(Color.fuelBorder).frame(height: 1), alignment: .top)
  }
}

struct LogoImage: View {
  var width: CGFloat = 56
  var body: some View {
    if let img = UIImage(named: "AppIcon") {
      Image(uiImage: img)
        .resizable().scaledToFit()
        .frame(width: width, height: width * 0.78)
    } else {
      Text("🛢️").font(.system(size: width * 0.7))
    }
  }
}

struct TopBar: View {
  @EnvironmentObject var store: Store
  @Environment(\.fuelTheme) var theme
  var syncText: String {
    if store.busy { return "同步中…" }
    if !store.hasKey { return "未连接 · 请在设置页填管理员密钥" }
    if let t = store.lastRefresh {
      let f = DateFormatter()
      f.dateFormat = "HH:mm:ss"
      let g = DateFormatter()
      g.dateFormat = "HH:mm"
      return "已同步 \(f.string(from: t)) · 数据一致 ✓ \(g.string(from: t))"
    }
    return "云端已连接"
  }
  var body: some View {
    HStack(alignment: .center, spacing: 10) {
      LogoImage(width: 58)
      VStack(alignment: .leading, spacing: 1) {
        Text("大明油管家").font(.system(size: 22, weight: .bold)).foregroundColor(.white)
        Text("v\(APP_VERSION)").font(.system(size: 13)).foregroundColor(.fuelSync)
      }
      Spacer()
      Text(syncText).font(.system(size: 13)).foregroundColor(.fuelSync)
        .multilineTextAlignment(.trailing)
    }
    .padding(.horizontal, 14).padding(.vertical, 10)
    .frame(maxWidth: .infinity)
    .background(LinearGradient(colors: [theme.primary, theme.primaryDark],
                               startPoint: .leading, endPoint: .trailing))
    .overlay(Rectangle().fill(Color.fuelGold).frame(height: 3), alignment: .bottom)
  }
}

struct Page<Content: View>: View {
  @EnvironmentObject var store: Store
  let content: Content
  init(@ViewBuilder content: () -> Content) { self.content = content() }
  var body: some View {
    ScrollView {
      VStack(spacing: 14) {
        content
        FooterView()
      }
      .padding(12)
    }
    .background(Color.fuelBg)
    .refreshable { await store.refresh() }
  }
}

struct FooterView: View {
  @Environment(\.fuelTheme) var theme
  @State var copied = false
  var body: some View {
    VStack(spacing: 6) {
      HStack(spacing: 8) {
        Link("🧭 大明产品导航", destination: URL(string: "https://dh.vi.gs")!)
          .font(.system(size: 14, weight: .semibold)).foregroundColor(theme.primary)
        Text("|").foregroundColor(.fuelBorder)
        Button(copied ? "💬 微信：nftscj（已复制）" : "💬 微信：nftscj（点按复制）") {
          UIPasteboard.general.string = "nftscj"
          copied = true
        }
        .font(.system(size: 14, weight: .semibold)).foregroundColor(theme.primary)
      }
      Text("大明油管家 v\(APP_VERSION)").font(.system(size: 13)).foregroundColor(.fuelSub)
    }
    .padding(.vertical, 10)
    .frame(maxWidth: .infinity)
  }
}

// MARK: - 通用组件

struct Card<Content: View>: View {
  @Environment(\.fuelTheme) var theme
  let title: String?
  var goldTop = false
  let content: Content
  init(title: String? = nil, goldTop: Bool = false, @ViewBuilder content: () -> Content) {
    self.title = title
    self.goldTop = goldTop
    self.content = content()
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      if let title {
        Text(title).font(.system(size: 18 * theme.scale, weight: .bold))
      }
      content
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(16)
    .background(Color.white)
    .cornerRadius(16)
    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.fuelBorder, lineWidth: 1))
    .overlay(alignment: .top) {
      if goldTop {
        RoundedRectangle(cornerRadius: 2).fill(Color.fuelGold)
          .frame(height: 4).padding(.horizontal, 10)
      }
    }
    .shadow(color: Color.black.opacity(0.05), radius: 4, y: 2)
  }
}

struct PrimaryButton: View {
  @Environment(\.fuelTheme) var theme
  let title: String
  var disabled = false
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      Text(title).font(.system(size: 17 * theme.scale, weight: .semibold))
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity).frame(minHeight: 54)
        .background(LinearGradient(colors: [theme.primary, theme.primaryDark],
                                   startPoint: .top, endPoint: .bottom))
        .foregroundColor(.white)
        .cornerRadius(12)
    }
    .disabled(disabled).opacity(disabled ? 0.5 : 1)
  }
}

struct SecondaryButton: View {
  @Environment(\.fuelTheme) var theme
  let title: String
  var disabled = false
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      Text(title).font(.system(size: 17 * theme.scale, weight: .semibold))
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity).frame(minHeight: 54)
        .background(Color.white).foregroundColor(theme.primary)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.primary, lineWidth: 2))
    }
    .disabled(disabled).opacity(disabled ? 0.5 : 1)
  }
}

struct SmallButton: View {
  @Environment(\.fuelTheme) var theme
  let title: String
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      Text(title).font(.system(size: 15 * theme.scale, weight: .semibold))
        .padding(.horizontal, 14).frame(height: 42)
        .background(Color.white).foregroundColor(theme.primary)
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.primary, lineWidth: 1.5))
    }
    .buttonStyle(.plain)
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

// 金边搜索框（照安卓）
struct GoldSearchField: View {
  let placeholder: String
  @Binding var text: String
  var body: some View {
    HStack(spacing: 8) {
      Text("🔍").font(.system(size: 18))
      TextField(placeholder, text: $text)
        .font(.system(size: 17))
        .autocorrectionDisabled().textInputAutocapitalization(.never)
      if !text.isEmpty {
        Button { text = "" } label: {
          Image(systemName: "xmark.circle.fill").foregroundColor(.fuelSub)
        }
        .buttonStyle(.plain)
      }
    }
    .padding(.horizontal, 14).frame(height: 58)
    .background(Color.white).cornerRadius(14)
    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.fuelGold, lineWidth: 2.5))
  }
}

// 普通输入框（照安卓设置页）
struct FuelField: View {
  let placeholder: String
  @Binding var text: String
  var keyboard: UIKeyboardType = .default
  var secure = false
  var body: some View {
    Group {
      if secure {
        SecureField(placeholder, text: $text)
      } else {
        TextField(placeholder, text: $text)
      }
    }
    .font(.system(size: 16))
    .autocorrectionDisabled().textInputAutocapitalization(.never)
    .keyboardType(keyboard)
    .padding(.horizontal, 12).frame(height: 54)
    .background(Color.white).cornerRadius(10)
    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.fuelInputBorder, lineWidth: 1.5))
  }
}

struct FieldLabel: View {
  let text: String
  var body: some View {
    Text(text).font(.system(size: 15, weight: .semibold))
      .frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct RecordRow: View {
  @Environment(\.fuelTheme) var theme
  let title: String
  let sub: String
  var note: String = ""
  var extra: String = ""
  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      Text(title).font(.system(size: 17 * theme.scale, weight: .bold))
      if !sub.isEmpty {
        Text(sub).font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
      }
      if !note.isEmpty {
        Text("备注：" + note).font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
      }
      if !extra.isEmpty {
        Text(extra).font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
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
      .padding(.horizontal, 16).padding(.vertical, 14)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(Color.white)
      .cornerRadius(16)
      .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.fuelBorder, lineWidth: 1))
      .shadow(color: Color.black.opacity(0.04), radius: 3, y: 1)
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
      .font(.system(size: 15))
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, 12).padding(.vertical, 10)
      .background(Color.fuelNoteBg).cornerRadius(10)
      .overlay(RoundedRectangle(cornerRadius: 10)
        .stroke(Color(red: 236 / 255, green: 210 / 255, blue: 122 / 255), lineWidth: 1))
  }
}

struct ViewHead: View {
  @Environment(\.fuelTheme) var theme
  let title: String
  let buttonTitle: String
  let action: () -> Void
  var body: some View {
    HStack(spacing: 10) {
      Text(title).font(.system(size: 24 * theme.scale, weight: .heavy))
      Spacer()
      Button(action: action) {
        Text(buttonTitle).font(.system(size: 17 * theme.scale, weight: .semibold))
          .padding(.horizontal, 20).frame(height: 56)
          .background(LinearGradient(colors: [theme.primary, theme.primaryDark],
                                     startPoint: .top, endPoint: .bottom))
          .foregroundColor(.white)
          .cornerRadius(12)
      }
      .buttonStyle(.plain)
    }
    .padding(.vertical, 4)
  }
}

// MARK: - 记录文案（照安卓截图口径）

func aiLine(_ r: Row) -> String {
  let op = r["sourceOperator"]?.s ?? ""
  return op.isEmpty ? "" : "AI代录：" + op
}

func readingText(_ u: Row) -> String {
  if let km = u["km"]?.n { return "\(fmtL(km)) km" }
  if let h = u["hours"]?.n { return "\(fmtL(h))H" }
  return ""
}

func usageSub(_ u: Row) -> String {
  var parts = [String((u["time"]?.s ?? "").prefix(10))]
  let catPlate = [u["category"]?.s ?? "", u["plate"]?.s ?? ""]
    .filter { !$0.isEmpty }.joined(separator: " ")
  if !catPlate.isEmpty { parts.append(catPlate) }
  let rd = readingText(u)
  if !rd.isEmpty { parts.append(rd) }
  return parts.filter { !$0.isEmpty }.joined(separator: " · ")
}

func refuelSub(_ r: Row) -> String {
  let bol = r["bol"]?.s ?? ""
  let before = r["meterBefore"]?.n.map { fmtL($0) } ?? "—"
  let after = r["meterAfter"]?.n.map { fmtL($0) } ?? "—"
  return "\(fmtTime(r["time"]?.s ?? "")) · BOL \(bol.isEmpty ? "—" : bol) · 油表 \(before) → \(after)"
}

// 账目归类：自用 / 监理及外部 / 87KM（一笔可同时记多个账）
func accountsOf(_ u: Row) -> Set<String> {
  var found = Set<String>()
  var texts: [String] = []
  for k in ["account", "accounts", "ledger", "ledgers", "book", "books", "purpose", "equipName"] {
    if let v = u[k] {
      if !v.s.isEmpty { texts.append(v.s) }
      for item in v.a where !item.s.isEmpty { texts.append(item.s) }
    }
  }
  let joined = texts.joined(separator: " ")
  if joined.contains("87KM") || joined.contains("87km") { found.insert("87KM") }
  if joined.contains("监理") || joined.contains("外部") { found.insert("监理及外部") }
  if joined.contains("自用") { found.insert("自用") }
  if found.isEmpty { found.insert("自用") }
  return found
}

func rowMatches(_ r: Row, query: String, keys: [String]) -> Bool {
  let q = query.trimmingCharacters(in: .whitespaces).lowercased()
  if q.isEmpty { return true }
  let tokens = q.split(separator: " ").map(String.init)
  var hay: [String] = []
  for k in keys {
    if let v = r[k] {
      if !v.s.isEmpty { hay.append(v.s.lowercased()) }
      if let n = v.n { hay.append(fmtL(n).replacingOccurrences(of: ",", with: "")); hay.append("\(fmtL(n))l") }
    }
  }
  let joined = hay.joined(separator: " ")
  return tokens.allSatisfy { joined.contains($0.replacingOccurrences(of: ",", with: "")) }
}

// MARK: - 首页

struct HomeView: View {
  @EnvironmentObject var store: Store
  @Environment(\.fuelTheme) var theme
  @State var sheet: SheetKind? = nil
  @State var globalQuery = ""
  @State var monthKey = ""

  var body: some View {
    Page {
      // 全局搜索
      Card(goldTop: true) {
        Text("🔍 全局搜索").font(.system(size: 19 * theme.scale, weight: .bold))
        GoldSearchField(placeholder: "搜车牌 / 机型 / 机型+车牌，", text: $globalQuery)
        Text("输入即搜全部台账（设备 / 用油 / 来油 / 校准）：可搜车牌（含尾号如 135）、机型（类别/设备名）、机型+车牌（空格分隔、顺序不限，如「挖掘机 小松」）、日期（如 2026-11-27、11-27）、升数带单位（如 135L、18000L）、供应商、经手人；支持拼音全拼/首字母（如 wajueji、fdj）。")
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
        if !globalQuery.trimmingCharacters(in: .whitespaces).isEmpty {
          let results = globalResults()
          if results.isEmpty {
            EmptyText(text: store.hasKey ? "没有搜到相关台账" : "先到设置页填管理员密钥并同步")
          }
          ForEach(Array(results.enumerated()), id: \.offset) { idx, item in
            RecordRow(title: item.0, sub: item.1, note: item.2)
            if idx < results.count - 1 { Divider() }
          }
        }
      }

      // 油罐卡
      Card(goldTop: true) {
        Text("CRCEG 1号罐 · 容量 \(fmtL(store.tankCapacity)) L")
          .font(.system(size: 16 * theme.scale)).foregroundColor(.fuelSub)
        HStack(alignment: .firstTextBaseline, spacing: 4) {
          Text(store.hasKey ? fmtL(store.remaining) : "—")
            .font(.system(size: 46 * theme.scale, weight: .heavy)).foregroundColor(theme.primary)
          Text("L").font(.system(size: 20)).foregroundColor(.fuelSub)
        }
        GeometryReader { geo in
          ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 7).fill(Color.fuelBarBg)
            RoundedRectangle(cornerRadius: 7)
              .fill(LinearGradient(colors: [theme.primary, Color.fuelGold],
                                   startPoint: .leading, endPoint: .trailing))
              .frame(width: geo.size.width * CGFloat(max(0, min(1, store.remaining / store.tankCapacity))))
          }
        }
        .frame(height: 14)
        if store.hasKey && store.isLow {
          Text("⚠ 低油预警：当前剩余 \(fmtL(store.remaining)) L，已不高于提醒值 \(fmtL(store.threshold)) L，请尽快安排送油！")
            .font(.system(size: 18 * theme.scale, weight: .heavy)).foregroundColor(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 14)
            .background(Color.fuelRed).cornerRadius(10)
        }
        if store.hasKey {
          if let est = estimateText() {
            NoteBox(text: est)
          }
          if store.adjusts.isEmpty {
            NoteBox(text: "尚无盘点校准记录，请做一次「盘点校准」对齐实际存量。")
          }
        } else {
          NoteBox(text: "还没填管理员密钥：到「设置」页输入后才能看云端数据。")
        }
        HStack(spacing: 10) {
          PrimaryButton(title: "+ 记一笔用油") { sheet = .usage }
          SecondaryButton(title: "+ 油罐加油") { sheet = .refuel }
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

      // 用油排行榜仪表盘
      Card(title: "用油排行榜仪表盘") {
        Text("按设备用油升数排行，可切本月/近30天/全部与账目筛选，点某台打开它的档案与导出。")
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
        PrimaryButton(title: "打开仪表盘") { sheet = .dashboard }
      }

      // 月度分账汇总
      Card(title: "月度分账汇总") {
        Menu {
          ForEach(monthOptions(), id: \.self) { m in
            Button(monthLabel(m)) { monthKey = m }
          }
        } label: {
          HStack {
            Text(monthLabel(currentMonthKey())).font(.system(size: 17)).foregroundColor(.primary)
            Spacer()
            Image(systemName: "chevron.up.chevron.down").foregroundColor(.fuelSub)
          }
          .padding(.horizontal, 14).frame(height: 56)
          .background(Color.white).cornerRadius(12)
          .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.fuelInputBorder, lineWidth: 1.5))
        }
        let s = monthlySummary()
        summaryRow("自用", s.0, s.1)
        Divider()
        summaryRow("监理及外部", s.2, s.3)
        Divider()
        summaryRow("87KM", s.4, s.5)
        Divider()
        summaryRow("总计", s.6, s.7)
        Text("一笔可同时记多个账，各账分别统计；总计按不重复笔数算。")
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
      }

      // 最近记录
      Card(title: "最近记录") {
        let recent = recentRows()
        if recent.isEmpty {
          EmptyText(text: store.hasKey ? "暂无记录" : "填密钥刷新后显示")
        }
        ForEach(Array(recent.enumerated()), id: \.offset) { idx, item in
          RecordRow(title: item.0, sub: item.1)
          if idx < recent.count - 1 { Divider() }
        }
      }

      // 盘点校准记录
      Card(title: "盘点校准记录") {
        let list = store.sortedDesc(store.adjusts)
        if list.isEmpty {
          EmptyText(text: "暂无校准记录")
        }
        ForEach(Array(list.enumerated()), id: \.offset) { idx, a in
          RecordRow(
            title: "实测 \(fmtL(a["measured"]?.n ?? 0)) L",
            sub: fmtTime(a["time"]?.s ?? "") + " · 系统 \(fmtL(a["system"]?.n ?? 0)) L · 差异 \(fmtL(a["delta"]?.n ?? 0)) L",
            note: a["note"]?.s ?? "", extra: aiLine(a))
          if idx < list.count - 1 { Divider() }
        }
      }
    }
    .sheet(item: $sheet) { kind in formSheet(kind) }
  }

  func summaryRow(_ name: String, _ liters: Double, _ count: Int) -> some View {
    Text("\(name)：\(fmtL(liters)) L · \(count) 笔")
      .font(.system(size: 17 * theme.scale, weight: .bold))
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.vertical, 4)
  }

  func estimateText() -> String? {
    let cutoff = dayString(Date().addingTimeInterval(-30 * 24 * 3600))
    let last30 = store.usages
      .filter { String(($0["time"]?.s ?? "").prefix(10)) >= cutoff }
      .reduce(0) { $0 + ($1["liters"]?.n ?? 0) }
    guard last30 > 0 else { return nil }
    let daily = last30 / 30
    let days = store.remaining / daily
    let f = DateFormatter()
    f.dateFormat = "yyyy-MM-dd"
    f.locale = Locale(identifier: "en_US_POSIX")
    let end = Date().addingTimeInterval(days * 24 * 3600)
    return "按最近30天日均 \(fmtL((daily * 10).rounded() / 10)) L 估算，库存还能用约 \(fmtL((days * 10).rounded() / 10)) 天，预计 \(f.string(from: end)) 用完"
  }

  func monthOptions() -> [String] {
    var set = Set<String>()
    for u in store.usages {
      let m = String((u["time"]?.s ?? "").prefix(7))
      if m.count == 7 { set.insert(m) }
    }
    set.insert(String(dayString(Date()).prefix(7)))
    return set.sorted(by: >)
  }

  func currentMonthKey() -> String {
    monthKey.isEmpty ? String(dayString(Date()).prefix(7)) : monthKey
  }

  func monthLabel(_ m: String) -> String {
    let parts = m.split(separator: "-")
    guard parts.count == 2, let mo = Int(parts[1]) else { return m }
    return "\(parts[0])年\(mo)月"
  }

  // (自用L, 自用笔, 监理L, 监理笔, 87KML, 87KM笔, 总L, 总笔)
  func monthlySummary() -> (Double, Int, Double, Int, Double, Int, Double, Int) {
    let mk = currentMonthKey()
    var selfL = 0.0, supL = 0.0, kmL = 0.0, totL = 0.0
    var selfC = 0, supC = 0, kmC = 0, totC = 0
    for u in store.usages where String((u["time"]?.s ?? "").prefix(7)) == mk {
      let liters = u["liters"]?.n ?? 0
      let acc = accountsOf(u)
      if acc.contains("自用") { selfL += liters; selfC += 1 }
      if acc.contains("监理及外部") { supL += liters; supC += 1 }
      if acc.contains("87KM") { kmL += liters; kmC += 1 }
      totL += liters; totC += 1
    }
    return (selfL, selfC, supL, supC, kmL, kmC, totL, totC)
  }

  func recentRows() -> [(String, String)] {
    var rows: [(String, String, String)] = []
    for r in store.refuels {
      let bol = r["bol"]?.s ?? ""
      var sub = String((r["time"]?.s ?? "").prefix(10)) + " · BOL " + (bol.isEmpty ? "—" : bol)
      let ai = aiLine(r)
      if !ai.isEmpty { sub += " · " + ai }
      rows.append((r["time"]?.s ?? "",
                   "[加油] \(r["supplier"]?.s ?? "") 加油 \(fmtL(r["liters"]?.n ?? 0)) L", sub))
    }
    for u in store.usages {
      var parts = [String((u["time"]?.s ?? "").prefix(10))]
      if let p = u["plate"]?.s, !p.isEmpty { parts.append(p) }
      let rd = readingText(u)
      if !rd.isEmpty { parts.append(rd) }
      let ai = aiLine(u)
      if !ai.isEmpty { parts.append(ai) }
      rows.append((u["time"]?.s ?? "",
                   "[用油] \(u["equipName"]?.s ?? "") 用油 \(fmtL(u["liters"]?.n ?? 0)) L",
                   parts.filter { !$0.isEmpty }.joined(separator: " · ")))
    }
    return rows.sorted { $0.0 > $1.0 }.prefix(8).map { ($0.1, $0.2) }
  }

  func globalResults() -> [(String, String, String)] {
    var out: [(String, String, String)] = []
    let keys = ["equipName", "name", "plate", "category", "time", "liters", "supplier",
                "handler", "sourceOperator", "bol", "note", "purpose"]
    for u in store.sortedDesc(store.usages) where rowMatches(u, query: globalQuery, keys: keys) {
      out.append(("[用油] \(u["equipName"]?.s ?? "") 用油 \(fmtL(u["liters"]?.n ?? 0)) L",
                  usageSub(u), u["note"]?.s ?? ""))
    }
    for r in store.sortedDesc(store.refuels) where rowMatches(r, query: globalQuery, keys: keys) {
      out.append(("[加油] \(r["supplier"]?.s ?? "") 加油 \(fmtL(r["liters"]?.n ?? 0)) L",
                  refuelSub(r), r["note"]?.s ?? ""))
    }
    for a in store.sortedDesc(store.adjusts) where rowMatches(a, query: globalQuery, keys: keys + ["measured"]) {
      out.append(("[校准] 实测 \(fmtL(a["measured"]?.n ?? 0)) L",
                  fmtTime(a["time"]?.s ?? ""), a["note"]?.s ?? ""))
    }
    for e in store.equipments where rowMatches(e, query: globalQuery, keys: keys) {
      out.append(("[设备] \(e["name"]?.s ?? "")\((e["plate"]?.s ?? "").isEmpty ? "" : "（\(e["plate"]?.s ?? "")）")",
                  e["category"]?.s ?? "", ""))
    }
    return Array(out.prefix(20))
  }
}

// MARK: - 用油排行榜仪表盘

struct DashboardView: View {
  @EnvironmentObject var store: Store
  @Environment(\.fuelTheme) var theme
  @State var range = "本月"
  @State var account = "全部账目"
  @State var detailEquip: Row? = nil
  @State var showDetail = false

  var body: some View {
    VStack(spacing: 0) {
      SheetHead(title: "用油排行榜仪表盘").padding(16)
      ScrollView {
        VStack(spacing: 14) {
          Card {
            Picker("时间", selection: $range) {
              ForEach(["本月", "近30天", "全部"], id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
            Picker("账目", selection: $account) {
              ForEach(["全部账目", "自用", "监理及外部", "87KM"], id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
            let rows = ranking()
            if rows.isEmpty {
              EmptyText(text: store.hasKey ? "该筛选下暂无用油记录" : "先到设置页填管理员密钥并同步")
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { idx, item in
              Button {
                if let eq = store.equipments.first(where: { ($0["name"]?.s ?? "") == item.0 }) {
                  detailEquip = eq
                  showDetail = true
                } else {
                  store.msg = "「\(item.0)」暂无设备档案，记一笔用油后自动建档"
                }
              } label: {
                VStack(alignment: .leading, spacing: 4) {
                  HStack {
                    Text("\(idx + 1). \(item.0)")
                      .font(.system(size: 16 * theme.scale, weight: .bold))
                      .foregroundColor(.primary)
                    Spacer()
                    Text("\(fmtL(item.1)) L · \(item.2) 笔")
                      .font(.system(size: 15 * theme.scale, weight: .semibold))
                      .foregroundColor(theme.primary)
                  }
                  GeometryReader { geo in
                    ZStack(alignment: .leading) {
                      RoundedRectangle(cornerRadius: 5).fill(Color.fuelBarBg)
                      RoundedRectangle(cornerRadius: 5)
                        .fill(LinearGradient(colors: [theme.primary, Color.fuelGold],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * CGFloat(item.1 / max(1, rows.first?.1 ?? 1)))
                    }
                  }
                  .frame(height: 10)
                }
              }
              .buttonStyle(.plain)
              if idx < rows.count - 1 { Divider() }
            }
            MsgBar()
          }
          FooterView()
        }
        .padding(12)
      }
    }
    .background(Color.fuelBg.ignoresSafeArea())
    .sheet(isPresented: $showDetail) {
      if let eq = detailEquip {
        NavigationView { EquipDetailView(eq: eq) }
          .navigationViewStyle(.stack)
      }
    }
  }

  func ranking() -> [(String, Double, Int)] {
    let monthPrefix = String(dayString(Date()).prefix(7))
    let cutoff = dayString(Date().addingTimeInterval(-30 * 24 * 3600))
    var totals: [String: (Double, Int)] = [:]
    for u in store.usages {
      let t = u["time"]?.s ?? ""
      if range == "本月" && String(t.prefix(7)) != monthPrefix { continue }
      if range == "近30天" && String(t.prefix(10)) < cutoff { continue }
      if account != "全部账目" && !accountsOf(u).contains(account) { continue }
      let name = u["equipName"]?.s ?? ""
      if name.isEmpty { continue }
      let cur = totals[name] ?? (0, 0)
      totals[name] = (cur.0 + (u["liters"]?.n ?? 0), cur.1 + 1)
    }
    return totals.map { ($0.key, $0.value.0, $0.value.1) }
      .sorted { $0.1 > $1.1 }
  }
}

// MARK: - 加油页

struct RefuelsView: View {
  @EnvironmentObject var store: Store
  @State var sheet: SheetKind? = nil
  @State var query = ""
  var filtered: [Row] {
    store.sortedDesc(store.refuels).filter {
      rowMatches($0, query: query,
                 keys: ["supplier", "bol", "time", "liters", "handler", "sourceOperator", "note"])
    }
  }
  var body: some View {
    Page {
      ViewHead(title: "油罐加油记录", buttonTitle: "+ 新增") { sheet = .refuel }
      GoldSearchField(placeholder: "搜供应商 / BOL / 日期 / 升数 / 经手人", text: $query)
      MsgBar()
      if filtered.isEmpty {
        EmptyText(text: store.hasKey ? "暂无加油记录" : "先到设置页填管理员密钥")
      }
      ForEach(Array(filtered.enumerated()), id: \.offset) { _, r in
        ItemCard {
          RecordRow(
            title: "\((r["supplier"]?.s ?? "").isEmpty ? "供应商未填" : r["supplier"]?.s ?? "") · \(fmtL(r["liters"]?.n ?? 0)) L",
            sub: refuelSub(r), note: r["note"]?.s ?? "", extra: aiLine(r))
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
    store.sortedDesc(store.usages).filter {
      rowMatches($0, query: query,
                 keys: ["equipName", "plate", "category", "time", "liters", "handler", "sourceOperator", "note"])
    }
  }
  var body: some View {
    Page {
      ViewHead(title: "设备用油记录", buttonTitle: "+ 新增") { sheet = .usage }
      GoldSearchField(placeholder: "搜车牌 / 机型 / 机型+车牌 / 日期", text: $query)
      MsgBar()
      if filtered.isEmpty {
        EmptyText(text: store.hasKey ? "暂无用油记录" : "先到设置页填管理员密钥")
      }
      ForEach(Array(filtered.enumerated()), id: \.offset) { _, u in
        ItemCard {
          RecordRow(title: "\(u["equipName"]?.s ?? "") · \(fmtL(u["liters"]?.n ?? 0)) L",
                    sub: usageSub(u), note: u["note"]?.s ?? "", extra: aiLine(u))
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

func equipTitle(_ eq: Row) -> String {
  let plate = eq["plate"]?.s ?? ""
  return (eq["name"]?.s ?? "") + (plate.isEmpty ? "" : "（\(plate)）")
}

struct EquipsView: View {
  @EnvironmentObject var store: Store
  @Environment(\.fuelTheme) var theme
  @State var sheet: SheetKind? = nil
  @State var query = ""
  var filtered: [Row] {
    store.equipments.filter {
      rowMatches($0, query: query, keys: ["name", "plate", "category", "aliases"])
    }
  }
  var body: some View {
    NavigationView {
      Page {
        ViewHead(title: "设备档案", buttonTitle: "+ 新增设备") { sheet = .addEquip }
        GoldSearchField(placeholder: "搜车牌 / 机型 / 机型+车牌，如", text: $query)
        Text("设备档案改名/改类别/改车牌：点设备档案编辑保存，同步该车全部台账；修改单独一条用油记录只改本条，不全局改动。其他名称（别名）在档案编辑里增删，报别名记油/搜索都能对上这台。")
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
          .frame(maxWidth: .infinity, alignment: .leading)
        MsgBar()
        if filtered.isEmpty {
          EmptyText(text: store.hasKey
            ? "暂无设备档案（点右上角「+ 新增设备」可提前录入，首次记用油也会自动建档）"
            : "先到设置页填管理员密钥")
        }
        ForEach(Array(filtered.enumerated()), id: \.offset) { _, eq in
          NavigationLink {
            EquipDetailView(eq: eq)
          } label: {
            ItemCard {
              HStack(alignment: .center, spacing: 14) {
                Text("🚜").font(.system(size: 40))
                  .frame(width: 76, height: 76)
                  .background(Color.fuelBg).cornerRadius(14)
                  .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.fuelBorder, lineWidth: 1))
                RecordRow(title: equipTitle(eq), sub: equipSub(eq))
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

  // 类别 · 累计 · 近30天 · 最近日期（照安卓截图）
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
    if let last = rows.first {
      parts.append("最近 " + String((last["time"]?.s ?? "").prefix(10)))
    }
    return parts.joined(separator: " · ")
  }
}

struct EquipDetailView: View {
  @EnvironmentObject var store: Store
  let eq: Row
  @State var shareItem: ShareItem? = nil
  var body: some View {
    let rows = equipUsages(store, eq)
    let total = rows.reduce(0) { $0 + ($1["liters"]?.n ?? 0) }
    ScrollView {
      VStack(spacing: 14) {
        Card {
          HStack(alignment: .center, spacing: 14) {
            Text("🚜").font(.system(size: 40))
              .frame(width: 76, height: 76)
              .background(Color.fuelBg).cornerRadius(14)
              .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.fuelBorder, lineWidth: 1))
            RecordRow(
              title: equipTitle(eq),
              sub: [eq["category"]?.s ?? "", "累计用油 \(fmtL(total)) L", "共 \(rows.count) 笔"]
                .filter { !$0.isEmpty }.joined(separator: " · "),
              note: eq["note"]?.s ?? "")
          }
          SecondaryButton(title: "导出本设备台账 .csv") {
            shareItem = exportDeviceCSV(store: store, eq: eq, rows: rows)
            if shareItem == nil { store.msg = "导出失败，请重试" }
          }
          NoteBox(text: "iOS 版暂无设备档案编辑接口：改名/改类别/改车牌/别名请在安卓版或网页版编辑，改完回 iOS 点「立即同步」即可看到。")
          MsgBar()
        }
        Card(title: "该设备用油记录") {
          if rows.isEmpty { EmptyText(text: "暂无用油记录") }
          ForEach(Array(rows.enumerated()), id: \.offset) { idx, u in
            RecordRow(title: "\(u["equipName"]?.s ?? "") · \(fmtL(u["liters"]?.n ?? 0)) L",
                      sub: usageSub(u), note: u["note"]?.s ?? "", extra: aiLine(u))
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
    .sheet(item: $shareItem) { item in ShareSheet(url: item.url) }
  }
}

// MARK: - 表单（sheet，复用 Store 写接口）

struct SheetHead: View {
  let title: String
  @Environment(\.dismiss) var dismiss
  @Environment(\.fuelTheme) var theme
  var body: some View {
    HStack {
      Text(title).font(.system(size: 20, weight: .heavy))
      Spacer()
      Button("✕ 关闭") { dismiss() }
        .font(.system(size: 15, weight: .semibold)).foregroundColor(theme.primary)
        .padding(.horizontal, 12).frame(height: 40)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.primary, lineWidth: 2))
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
  @State var supplier = "PUMA"
  @State var bol = ""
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
          TextField("送货单 / BOL 号（可空）", text: $bol)
            .autocorrectionDisabled()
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
            bol: bol,
            meterBefore: meterBefore.isEmpty ? nil : Double(meterBefore),
            meterAfter: meterAfter.isEmpty ? nil : Double(meterAfter))
          if ok { dismiss() }
        }
      }
      Button("再改改", role: .cancel) {}
    } message: {
      Text("加油升数：\(liters) L\n供应商：\(supplier.isEmpty ? "未填" : supplier)\nBOL：\(bol.isEmpty ? "未填" : bol)\n日期：\(dayString(date))\n记录人：\(store.operatorName)\n记完剩余约 \(fmtL(store.remaining + (litersVal ?? 0))) L")
    }
  }
}

// 盘点校准：云端无 adjust 写接口，只算差异如实说明，不假装提交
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

// 新增设备：云端无设备写接口，只做说明
struct AddEquipInfoView: View {
  @Environment(\.dismiss) var dismiss
  var body: some View {
    VStack(spacing: 0) {
      SheetHead(title: "新增设备").padding(16)
      ScrollView {
        VStack(spacing: 14) {
          Card {
            NoteBox(text: "iOS 版暂无新增设备写接口，不能在这里把新设备写进云端。")
            Text("两个办法：\n1. 在安卓版或网页版「设备」页点「+ 新增设备」提前录入，录完回 iOS 点「立即同步」就能看到；\n2. 直接记一笔该设备的用油（首页「+ 记一笔用油」填设备名/车牌），首次记用油会自动建档。")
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

// MARK: - 分享 / 导出 / 备份工具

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

func writeTempFile(_ name: String, _ data: Data) -> ShareItem? {
  let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
  do {
    try data.write(to: url, options: .atomic)
    return ShareItem(url: url)
  } catch {
    return nil
  }
}

func writeCSVFile(_ name: String, _ lines: [String]) -> ShareItem? {
  let text = "\u{FEFF}" + lines.joined(separator: "\r\n") + "\r\n"
  return writeTempFile(name, Data(text.utf8))
}

let USAGE_HEADER = ["时间", "设备名称", "类别", "车牌", "公里数", "工作小时", "用油升数L",
                    "领用人/驾驶人", "用途/作业区", "备注", "记录人"]

func usageCSVLine(_ u: Row) -> String {
  csvLine([fmtTime(u["time"]?.s ?? ""), u["equipName"]?.s ?? "", u["category"]?.s ?? "",
           u["plate"]?.s ?? "", numStr(u["km"]?.n), numStr(u["hours"]?.n),
           numStr(u["liters"]?.n), u["handler"]?.s ?? "", u["purpose"]?.s ?? "",
           u["note"]?.s ?? "", u["sourceOperator"]?.s ?? ""])
}

@MainActor func exportDeviceCSV(store: Store, eq: Row, rows: [Row]) -> ShareItem? {
  let total = rows.reduce(0) { $0 + ($1["liters"]?.n ?? 0) }
  var lines: [String] = []
  lines.append(csvLine(["大明油管家单台设备台账", "设备", eq["name"]?.s ?? "",
                        "车牌", eq["plate"]?.s ?? "", "类别", eq["category"]?.s ?? "",
                        "累计用油L", numStr(total)]))
  lines.append(csvLine(USAGE_HEADER))
  for u in rows { lines.append(usageCSVLine(u)) }
  let safeName = (eq["name"]?.s ?? "设备").replacingOccurrences(of: "/", with: "-")
  return writeCSVFile("大明油管家-\(safeName)-台账-\(dayString(Date())).csv", lines)
}

// 简单 A4 文本 PDF（iOS 版 A4 表导出；安卓为排版 PDF，内容口径一致）
func makePDFFile(_ name: String, title: String, lines: [String]) -> ShareItem? {
  let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842)
  let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
  let data = renderer.pdfData { ctx in
    var y: CGFloat = 40
    ctx.beginPage()
    let titleAttrs: [NSAttributedString.Key: Any] = [
      .font: UIFont.boldSystemFont(ofSize: 16), .foregroundColor: UIColor.black]
    title.draw(at: CGPoint(x: 40, y: y), withAttributes: titleAttrs)
    y += 30
    let attrs: [NSAttributedString.Key: Any] = [
      .font: UIFont.systemFont(ofSize: 10), .foregroundColor: UIColor.black]
    for line in lines {
      if y > 800 {
        ctx.beginPage()
        y = 40
      }
      (line as NSString).draw(at: CGPoint(x: 40, y: y), withAttributes: attrs)
      y += 15
    }
  }
  return writeTempFile(name, data)
}

func backupDir() -> URL {
  let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
  let dir = docs.appendingPathComponent("backups", isDirectory: true)
  try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
  return dir
}

func backupFiles() -> [URL] {
  let files = (try? FileManager.default.contentsOfDirectory(
    at: backupDir(), includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
  return files.filter { $0.pathExtension == "json" }
    .sorted { $0.lastPathComponent > $1.lastPathComponent }
}

@MainActor func snapshotData(_ store: Store) -> Data? {
  let snap: [String: JSONValue] = [
    "app": .str("大明油管家"), "version": .str(APP_VERSION),
    "exportedAt": .str(dayString(Date())),
    "usages": .arr(store.usages.map { .obj($0) }),
    "refuels": .arr(store.refuels.map { .obj($0) }),
    "adjusts": .arr(store.adjusts.map { .obj($0) }),
    "equipments": .arr(store.equipments.map { .obj($0) }),
  ]
  return try? JSONEncoder().encode(JSONValue.obj(snap))
}

@MainActor func applySnapshot(_ store: Store, _ data: Data) -> Bool {
  guard let j = try? JSONDecoder().decode(JSONValue.self, from: data) else { return false }
  let o = j.o
  store.usages = (o["usages"]?.a ?? []).map { $0.o }
  store.refuels = (o["refuels"]?.a ?? []).map { $0.o }
  store.adjusts = (o["adjusts"]?.a ?? []).map { $0.o }
  store.equipments = (o["equipments"]?.a ?? []).map { $0.o }
  return true
}

// MARK: - 设置页（卡片顺序照安卓截图）

struct SettingsView: View {
  @EnvironmentObject var store: Store
  @Environment(\.fuelTheme) var theme
  @AppStorage("skin") var skin = "深海蓝金"
  @AppStorage("fontSize") var fontSize = "小"
  @AppStorage("backupEmail") var backupEmail = ""
  @AppStorage("autoBackup") var autoBackup = true
  @State var keyInput = ""
  @State var baseInput = ""
  @State var thresholdInput = ""
  @State var memberName = ""
  @State var memberEmail = ""
  @State var memberRole = "成员（可看可记，只能改自己的，不能删）"
  @State var exportQuery = ""
  @State var exportEquipName = ""
  @State var timeRange = "全部时间"
  @State var shareItem: ShareItem? = nil
  @State var showImporter = false
  @State var backupCount = 0
  @State var latestBackup = ""
  @State var checkingUpdate = false

  var body: some View {
    Page {
      // 版本卡
      Card(goldTop: true) {
        HStack(alignment: .center, spacing: 14) {
          LogoImage(width: 84)
          VStack(alignment: .leading, spacing: 4) {
            Text("大明油管家 v\(APP_VERSION)")
              .font(.system(size: 21 * theme.scale, weight: .bold)).foregroundColor(theme.primary)
            Text("燃油单独台账，不进仓库主台账。离线优先：无网络时照常记录，联网后自动同步。")
              .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
          }
        }
        PrimaryButton(title: checkingUpdate ? "检查中…" : "检查更新", disabled: checkingUpdate) {
          Task { await checkUpdate() }
        }
        MsgBar()
      }

      // 账号
      Card(title: "账号") {
        Text(store.hasKey ? "当前登录：Peter（管理员）" : "当前登录：未登录（未填管理员密钥）")
          .font(.system(size: 15 * theme.scale)).foregroundColor(.fuelSub)
        SecondaryButton(title: "退出登录", disabled: !store.hasKey) {
          store.clearKey()
          store.msg = "已退出登录（本机管理员密钥已清除）"
        }
      }

      // 成员管理（管理员）
      Card(title: "成员管理（管理员）") {
        Text("给同事开账号：填名字选角色即可，登录密码统一 520；同事在自己手机用名字+520 登录，看/写同一份数据。")
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
        FieldLabel(text: "成员名字")
        FuelField(placeholder: "如 张三", text: $memberName)
        FieldLabel(text: "邮箱（可选，油量预警邮件发到这里）")
        FuelField(placeholder: "如 zhangsan@example.com", text: $memberEmail, keyboard: .emailAddress)
        FieldLabel(text: "角色")
        Picker("角色", selection: $memberRole) {
          Text("成员（可看可记，只能改自己的，不能删）")
            .tag("成员（可看可记，只能改自己的，不能删）")
          Text("管理员（全部权限）").tag("管理员（全部权限）")
        }
        .pickerStyle(.menu)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8).frame(height: 54)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.fuelInputBorder, lineWidth: 1.5))
        HStack(spacing: 10) {
          PrimaryButton(title: "加成员（密码520）") { memberNotConnected() }
          SecondaryButton(title: "刷新列表") { memberNotConnected() }
        }
        NoteBox(text: "iOS 版暂未接通成员管理接口：加成员/成员列表请在安卓版操作，上面填写不会提交。")
      }

      // 云同步
      Card(title: "云同步") {
        FieldLabel(text: "同步服务地址")
        FuelField(placeholder: "同步服务地址", text: $baseInput, keyboard: .URL)
        FieldLabel(text: "管理员密钥（iOS 用，与同步口令不是同一把）")
        Text(store.hasKey ? "状态：已保存（本机 Keychain）" : "状态：未保存")
          .font(.system(size: 14)).foregroundColor(store.hasKey ? .green : .orange)
        FuelField(placeholder: "请输入管理员密钥", text: $keyInput, secure: true)
        HStack(spacing: 10) {
          PrimaryButton(title: "保存设置", disabled: store.busy) {
            Task { await saveSyncSettings() }
          }
          SecondaryButton(title: store.busy ? "同步中…" : "立即同步",
                          disabled: store.busy || !store.hasKey) {
            Task { await store.refresh() }
          }
        }
        Text(syncStatusText())
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
        Text("密钥只存本机 Keychain，不写进源码。")
          .font(.system(size: 13)).foregroundColor(.fuelSub)
        MsgBar()
      }

      // 剩余量提醒
      Card(title: "剩余量提醒") {
        Text("剩余油量提醒值（升）——剩余 ≤ 此值时首页红底大字横幅提醒，并随同步上报")
          .font(.system(size: 15 * theme.scale, weight: .semibold))
        FuelField(placeholder: "提醒值 L", text: $thresholdInput, keyboard: .decimalPad)
        SecondaryButton(title: "保存提醒值") {
          if let v = Double(thresholdInput) {
            store.setThreshold(v)
            store.msg = "提醒值已保存（iOS 版只存本机，暂不上报云端）"
          } else {
            store.msg = "提醒值要填数字"
          }
        }
        Text("当前提醒值 \(fmtL(store.threshold)) L（服务端缺省 5000 L）。")
          .font(.system(size: 14)).foregroundColor(.fuelSub)
      }

      // 邮件云备份
      Card(title: "邮件云备份") {
        FieldLabel(text: "备份收件邮箱")
        FuelField(placeholder: "备份收件邮箱", text: $backupEmail, keyboard: .emailAddress)
        Toggle(isOn: $autoBackup) {
          Text("自动备份（超 24 小时未备份且联网时自动发一次，不输密码）")
            .font(.system(size: 15 * theme.scale))
        }
        .toggleStyle(.switch)
        HStack(spacing: 10) {
          SecondaryButton(title: "保存备份设置") {
            store.msg = "备份设置已保存（本机）"
          }
          PrimaryButton(title: "立即备份（需操作密码（520））") { mailBackupNotConnected() }
        }
        SecondaryButton(title: "发件邮箱设置（安卓·与智仓同款）") { mailBackupNotConnected() }
        Text("上次成功备份：从未；通道：iOS 版暂未接通邮件云备份，备份请在安卓版操作。")
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
        FieldLabel(text: "备份日志（最近）")
        Text("暂无备份记录")
          .font(.system(size: 14)).foregroundColor(.fuelSub)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.horizontal, 12).frame(height: 44)
          .background(Color.fuelBg).cornerRadius(8)
      }

      // 导出台账
      Card(title: "导出台账（真 xlsx · 导出需操作密码（520））") {
        Text("iOS 版导出为 CSV / PDF（安卓版为 xlsx），用当前已同步数据生成，可分享到微信/文件/邮件。导出前建议先点「立即同步」。")
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
        PrimaryButton(title: "导出全量燃油台账 .csv", disabled: !store.hasKey) { exportAll() }
        Text("A4 机械设备加油表（手写表格式 · 一页 31 行 · 签名留空 · 分两次导出）：")
          .font(.system(size: 15 * theme.scale, weight: .semibold))
        HStack(spacing: 10) {
          PrimaryButton(title: "导出 A4 自用总表 Excel", disabled: !store.hasKey) {
            exportA4(account: "自用", pdf: false)
          }
          PrimaryButton(title: "导出 A4 自用总表 PDF", disabled: !store.hasKey) {
            exportA4(account: "自用", pdf: true)
          }
        }
        HStack(spacing: 10) {
          SecondaryButton(title: "导出 A4 分表 Excel", disabled: !store.hasKey) {
            exportA4(account: "分表", pdf: false)
          }
          SecondaryButton(title: "导出 A4 分表 PDF", disabled: !store.hasKey) {
            exportA4(account: "分表", pdf: true)
          }
        }
        Text("自用是总表（含全部记录）；分表含监理及外部、87KM 两张。A4 表时间范围与下方「单台设备导出」共用同一个选择（默认全部时间）。")
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
        Text("单台设备导出：搜索设备名/车牌，点选一台只导出它的用油记录")
          .font(.system(size: 15 * theme.scale, weight: .semibold))
        FuelField(placeholder: "搜设备名或车牌，如 厨房、WAJ095；点选一台", text: $exportQuery)
        ForEach(Array(exportCandidates().enumerated()), id: \.offset) { _, eq in
          Button {
            exportEquipName = eq["name"]?.s ?? ""
            exportQuery = equipTitle(eq)
          } label: {
            HStack {
              Text(equipTitle(eq)).foregroundColor(.primary)
              Spacer()
              if exportEquipName == (eq["name"]?.s ?? "") {
                Text("✓ 已选").foregroundColor(theme.primary).font(.system(size: 14, weight: .bold))
              }
            }
            .padding(.horizontal, 12).frame(height: 46)
            .overlay(RoundedRectangle(cornerRadius: 10)
              .stroke(exportEquipName == (eq["name"]?.s ?? "") ? Color.fuelGold : Color.fuelBorder,
                      lineWidth: exportEquipName == (eq["name"]?.s ?? "") ? 2 : 1))
          }
          .buttonStyle(.plain)
        }
        FieldLabel(text: "时间范围（单台设备 / A4 加油表共用）")
        Picker("时间范围", selection: $timeRange) {
          ForEach(["全部时间", "本月", "近30天", "近90天", "本年"], id: \.self) { Text($0).tag($0) }
        }
        .pickerStyle(.menu)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8).frame(height: 54)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.fuelInputBorder, lineWidth: 1.5))
        SecondaryButton(title: "导出本设备台账 .csv",
                        disabled: !store.hasKey || exportEquipName.isEmpty) {
          exportDevice()
        }
      }

      // 数据备份 / 恢复
      Card(title: "数据备份 / 恢复") {
        HStack(spacing: 10) {
          SecondaryButton(title: "立即备份到本机", disabled: !store.hasKey) { backupNow() }
          SecondaryButton(title: "导出备份文件") { exportBackup() }
        }
        HStack(spacing: 10) {
          SecondaryButton(title: "导入备份文件恢复") { showImporter = true }
          SecondaryButton(title: "恢复首次同步前备份") { restoreFirstSync() }
        }
        Text(backupCount > 0
          ? "本机已有 \(backupCount) 份备份（最近：\(latestBackup)）"
          : "本机暂无备份")
          .font(.system(size: 14 * theme.scale)).foregroundColor(.fuelSub)
        MsgBar()
      }

      // 外观（皮肤 / 字体大小）
      Card(title: "外观（皮肤 / 字体大小）") {
        Text("皮肤（点选即时生效，本机保存）")
          .font(.system(size: 15 * theme.scale, weight: .semibold))
        let skins: [(String, [Color])] = [
          ("深海蓝金", [Color(red: 20 / 255, green: 69 / 255, blue: 110 / 255), Color.fuelGold]),
          ("翡翠绿", [Color(red: 7 / 255, green: 94 / 255, blue: 74 / 255), Color.fuelGold]),
          ("曜石暗夜", [Color(red: 18 / 255, green: 20 / 255, blue: 26 / 255), Color.fuelGold]),
          ("暖阳橙", [Color(red: 194 / 255, green: 84 / 255, blue: 18 / 255),
                      Color(red: 20 / 255, green: 69 / 255, blue: 110 / 255)]),
        ]
        ForEach([0, 2], id: \.self) { row in
          HStack(spacing: 10) {
            ForEach([row, row + 1], id: \.self) { i in
              Button {
                skin = skins[i].0
              } label: {
                VStack(spacing: 6) {
                  RoundedRectangle(cornerRadius: 8)
                    .fill(LinearGradient(colors: skins[i].1, startPoint: .leading, endPoint: .trailing))
                    .frame(height: 26)
                  Text(skins[i].0).font(.system(size: 16, weight: .semibold)).foregroundColor(.primary)
                }
                .padding(10).frame(maxWidth: .infinity)
                .overlay(RoundedRectangle(cornerRadius: 12)
                  .stroke(skin == skins[i].0 ? Color.fuelGold : Color.fuelBorder,
                          lineWidth: skin == skins[i].0 ? 2.5 : 1))
              }
              .buttonStyle(.plain)
            }
          }
        }
        Text("字体大小（点选即时生效，本机保存）")
          .font(.system(size: 15 * theme.scale, weight: .semibold))
        ForEach([0, 2], id: \.self) { row in
          HStack(spacing: 10) {
            ForEach([row, row + 1], id: \.self) { i in
              let name = ["小", "标准", "大", "特大"][i]
              Button {
                fontSize = name
              } label: {
                Text(name).font(.system(size: 17, weight: .semibold)).foregroundColor(.primary)
                  .frame(maxWidth: .infinity).frame(height: 56)
                  .overlay(RoundedRectangle(cornerRadius: 12)
                    .stroke(fontSize == name ? Color.fuelGold : Color.fuelBorder,
                            lineWidth: fontSize == name ? 2.5 : 1))
              }
              .buttonStyle(.plain)
            }
          }
        }
      }
    }
    .onAppear {
      thresholdInput = fmtL(store.threshold).replacingOccurrences(of: ",", with: "")
      baseInput = store.base
      refreshBackupInfo()
    }
    .sheet(item: $shareItem) { item in ShareSheet(url: item.url) }
    .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
      importBackup(result)
    }
  }

  func syncStatusText() -> String {
    if let t = store.lastRefresh {
      let f = DateFormatter()
      f.dateFormat = "HH:mm:ss"
      let g = DateFormatter()
      g.dateFormat = "HH:mm"
      return "状态：已同步 \(f.string(from: t)) · 数据一致 ✓ \(g.string(from: t))；服务地址：\(store.base)"
    }
    return "状态：\(store.hasKey ? "云端已连接，尚未同步" : "未连接")；服务地址：\(store.base)"
  }

  func memberNotConnected() {
    store.msg = "iOS 版暂未接通成员管理接口，请在安卓版操作"
  }

  func mailBackupNotConnected() {
    store.msg = "iOS 版暂未接通邮件云备份，请在安卓版操作（或用下方「数据备份 / 恢复」导出备份文件）"
  }

  func checkUpdate() async {
    checkingUpdate = true
    defer { checkingUpdate = false }
    let url = URL(string: "https://raw.githubusercontent.com/ijw90000/fuel-ios/main/Fuel/Info.plist")!
    do {
      let (data, _) = try await URLSession.shared.data(from: url)
      let text = String(data: data, encoding: .utf8) ?? ""
      if let r = text.range(of: "<key>CFBundleShortVersionString</key><string>"),
         let end = text.range(of: "</string>", range: r.upperBound..<text.endIndex) {
        let latest = String(text[r.upperBound..<end.lowerBound])
        store.msg = latest == APP_VERSION
          ? "已是最新版 v\(APP_VERSION)（与安卓版对齐）"
          : "云端已有 v\(latest)，当前 v\(APP_VERSION)，请下载新包用 SideStore 更新"
      } else {
        store.msg = "检查更新失败：没读到云端版本号"
      }
    } catch {
      store.msg = "检查更新失败：网络异常"
    }
  }

  func saveSyncSettings() async {
    let b = baseInput.trimmingCharacters(in: .whitespaces)
    if !b.isEmpty && b != store.base {
      store.setBase(b)
    }
    if !keyInput.isEmpty {
      if await store.verifyAndSaveKey(keyInput) { keyInput = "" }
    } else {
      store.msg = "设置已保存"
      if store.hasKey { await store.refresh() }
    }
  }

  func inRange(_ time: String) -> Bool {
    let day = String(time.prefix(10))
    switch timeRange {
    case "本月": return String(time.prefix(7)) == String(dayString(Date()).prefix(7))
    case "近30天": return day >= dayString(Date().addingTimeInterval(-30 * 24 * 3600))
    case "近90天": return day >= dayString(Date().addingTimeInterval(-90 * 24 * 3600))
    case "本年": return String(time.prefix(4)) == String(dayString(Date()).prefix(4))
    default: return true
    }
  }

  func exportCandidates() -> [Row] {
    let q = exportQuery.trimmingCharacters(in: .whitespaces)
    if q.isEmpty { return [] }
    return Array(store.equipments.filter {
      rowMatches($0, query: q, keys: ["name", "plate", "category"])
    }.prefix(6))
  }

  func exportAll() {
    var lines: [String] = []
    lines.append(csvLine(["大明油管家全量燃油台账", "导出时间", dayString(Date()),
                          "当前剩余L", numStr(store.remaining)]))
    lines.append("")
    lines.append(csvLine(["用油记录"]))
    lines.append(csvLine(USAGE_HEADER))
    for u in store.sortedDesc(store.usages) { lines.append(usageCSVLine(u)) }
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
    lines.append(csvLine(["时间", "实测存量L", "系统计算存量L", "差异L", "备注", "记录人"]))
    for a in store.sortedDesc(store.adjusts) {
      lines.append(csvLine([
        fmtTime(a["time"]?.s ?? ""), numStr(a["measured"]?.n), numStr(a["system"]?.n),
        numStr(a["delta"]?.n), a["note"]?.s ?? "", a["sourceOperator"]?.s ?? ""]))
    }
    shareItem = writeCSVFile("大明油管家台账-\(dayString(Date())).csv", lines)
    if shareItem == nil { store.msg = "导出失败，请重试" }
  }

  func exportA4(account: String, pdf: Bool) {
    let groups: [(String, [Row])]
    if account == "分表" {
      groups = [("监理及外部", store.sortedDesc(store.usages).filter {
                   accountsOf($0).contains("监理及外部") && inRange($0["time"]?.s ?? "") }),
                ("87KM", store.sortedDesc(store.usages).filter {
                   accountsOf($0).contains("87KM") && inRange($0["time"]?.s ?? "") })]
    } else {
      groups = [("自用总表", store.sortedDesc(store.usages).filter { inRange($0["time"]?.s ?? "") })]
    }
    if pdf {
      var lines: [String] = []
      for (name, rows) in groups {
        lines.append("== \(name)（\(timeRange)）共 \(rows.count) 笔，合计 \(fmtL(rows.reduce(0) { $0 + ($1["liters"]?.n ?? 0) })) L ==")
        for u in rows {
          lines.append("\(String((u["time"]?.s ?? "").prefix(10)))  \(u["equipName"]?.s ?? "")  \(u["plate"]?.s ?? "")  \(readingText(u))  \(fmtL(u["liters"]?.n ?? 0)) L")
        }
        lines.append("")
      }
      lines.append("签名：____________")
      shareItem = makePDFFile("大明油管家A4\(account)-\(dayString(Date())).pdf",
                              title: "A4 机械设备加油表（\(account) · \(timeRange)）", lines: lines)
    } else {
      var lines: [String] = []
      for (name, rows) in groups {
        lines.append(csvLine(["A4 机械设备加油表", name, timeRange,
                              "合计L", numStr(rows.reduce(0) { $0 + ($1["liters"]?.n ?? 0) })]))
        lines.append(csvLine(USAGE_HEADER))
        for u in rows { lines.append(usageCSVLine(u)) }
        lines.append("")
      }
      shareItem = writeCSVFile("大明油管家A4\(account)-\(dayString(Date())).csv", lines)
    }
    if shareItem == nil { store.msg = "导出失败，请重试" }
  }

  func exportDevice() {
    guard let eq = store.equipments.first(where: { ($0["name"]?.s ?? "") == exportEquipName }) else {
      store.msg = "请先搜索并点选一台设备"
      return
    }
    let rows = equipUsages(store, eq).filter { inRange($0["time"]?.s ?? "") }
    shareItem = exportDeviceCSV(store: store, eq: eq, rows: rows)
    if shareItem == nil { store.msg = "导出失败，请重试" }
  }

  func refreshBackupInfo() {
    let files = backupFiles()
    backupCount = files.count
    latestBackup = files.first?.deletingPathExtension().lastPathComponent ?? ""
  }

  func backupNow() {
    guard let data = snapshotData(store) else {
      store.msg = "备份失败，请重试"
      return
    }
    let f = DateFormatter()
    f.dateFormat = "yyyyMMdd-HHmmss"
    let name = "backup-\(f.string(from: Date())).json"
    do {
      try data.write(to: backupDir().appendingPathComponent(name), options: .atomic)
      refreshBackupInfo()
      store.msg = "已备份到本机：\(name)"
    } catch {
      store.msg = "备份失败：\(error.localizedDescription)"
    }
  }

  func exportBackup() {
    if let first = backupFiles().first {
      shareItem = ShareItem(url: first)
      return
    }
    guard store.hasKey, let data = snapshotData(store) else {
      store.msg = "暂无备份文件：先同步数据再点「立即备份到本机」"
      return
    }
    shareItem = writeTempFile("大明油管家备份-\(dayString(Date())).json", data)
    if shareItem == nil { store.msg = "导出备份失败，请重试" }
  }

  func importBackup(_ result: Result<URL, Error>) {
    switch result {
    case .success(let url):
      let scoped = url.startAccessingSecurityScopedResource()
      defer { if scoped { url.stopAccessingSecurityScopedResource() } }
      if let data = try? Data(contentsOf: url), applySnapshot(store, data) {
        store.msg = "已导入备份到本机显示（未写回云端，点「立即同步」恢复云端数据）"
      } else {
        store.msg = "导入失败：文件不是大明油管家备份"
      }
    case .failure:
      store.msg = "导入已取消"
    }
  }

  func restoreFirstSync() {
    let url = backupDir().appendingPathComponent("before_first_sync.json")
    if let data = try? Data(contentsOf: url), applySnapshot(store, data) {
      store.msg = "已恢复首次同步前备份到本机显示（未写回云端，点「立即同步」恢复云端数据）"
    } else {
      store.msg = "本机暂无首次同步前备份"
    }
  }
}
