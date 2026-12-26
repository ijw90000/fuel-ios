import SwiftUI

let CATEGORIES = ["挖掘机", "装载机", "推土机", "平地机", "压路机", "摊铺机", "自卸车", "大货车",
  "洒水车", "油罐车", "混凝土搅拌车", "混凝土泵车", "汽车吊", "叉车", "皮卡车", "客车",
  "发电机", "空压机", "水泵", "电焊机", "夯机", "照明灯车", "其他"]

struct RootView: View {
  @EnvironmentObject var store: Store
  var body: some View {
    TabView {
      HomeView().tabItem { Label("首页", systemImage: "fuelpump.fill") }
      RecordsView().tabItem { Label("记录", systemImage: "list.bullet") }
      UsageFormView().tabItem { Label("记用油", systemImage: "minus.circle.fill") }
      RefuelFormView().tabItem { Label("记进油", systemImage: "plus.circle.fill") }
      SettingsView().tabItem { Label("设置", systemImage: "gearshape.fill") }
    }
    .task { if store.hasKey && store.lastRefresh == nil { await store.refresh() } }
  }
}

struct MsgBar: View {
  @EnvironmentObject var store: Store
  var body: some View {
    if !store.msg.isEmpty {
      Text(store.msg).font(.footnote).foregroundColor(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}

struct HomeView: View {
  @EnvironmentObject var store: Store
  var body: some View {
    NavigationView {
      List {
        Section {
          VStack(alignment: .leading, spacing: 8) {
            Text("油罐剩余油量").font(.subheadline).foregroundColor(.secondary)
            HStack(alignment: .firstTextBaseline) {
              Text(fmtL(store.remaining)).font(.system(size: 44, weight: .bold))
                .foregroundColor(store.isLow && store.hasKey ? .red : .primary)
              Text("L").font(.title3).foregroundColor(.secondary)
            }
            ProgressView(value: max(0, min(1, store.remaining / store.tankCapacity)))
              .tint(store.isLow ? .red : .blue)
            Text("CRCEG 1号罐 · 容量 \(fmtL(store.tankCapacity)) L · 预警值 \(fmtL(store.threshold)) L")
              .font(.footnote).foregroundColor(.secondary)
            if store.hasKey && store.isLow {
              Text("⚠ 低油预警：剩余已不高于 \(fmtL(store.threshold)) L，请尽快安排送油")
                .font(.subheadline).bold().foregroundColor(.red)
            }
            if !store.hasKey {
              Text("还没填管理员密钥：到「设置」页输入后才能看云端数据。")
                .font(.subheadline).foregroundColor(.orange)
            }
            if let t = store.lastRefresh {
              Text("上次刷新：\(t.formatted(date: .abbreviated, time: .shortened)) · 用油 \(store.usages.count) 笔 · 进油 \(store.refuels.count) 笔 · 设备 \(store.equipments.count) 台")
                .font(.footnote).foregroundColor(.secondary)
            }
            MsgBar()
          }
          .padding(.vertical, 4)
        }
        Section("最近记录") {
          let recent = recentRows()
          if recent.isEmpty {
            Text(store.hasKey ? "暂无记录" : "填密钥刷新后显示").foregroundColor(.secondary)
          }
          ForEach(Array(recent.enumerated()), id: \.offset) { _, item in
            VStack(alignment: .leading, spacing: 2) {
              Text(item.0).font(.body)
              Text(item.1).font(.footnote).foregroundColor(.secondary)
            }
          }
        }
      }
      .navigationTitle("油管家")
      .toolbar {
        Button {
          Task { await store.refresh() }
        } label: {
          if store.busy { ProgressView() } else { Image(systemName: "arrow.clockwise") }
        }
        .disabled(store.busy || !store.hasKey)
      }
      .refreshable { await store.refresh() }
    }
  }
  func recentRows() -> [(String, String)] {
    var rows: [(String, String, String)] = []
    for r in store.refuels {
      rows.append((r["time"]?.s ?? "", "[进油] \(r["supplier"]?.s ?? "") \(fmtL(r["liters"]?.n ?? 0)) L",
                   fmtTime(r["time"]?.s ?? "") + ((r["sourceOperator"]?.s ?? "").isEmpty ? "" : " · AI代录：\(r["sourceOperator"]?.s ?? "")")))
    }
    for u in store.usages {
      rows.append((u["time"]?.s ?? "", "[用油] \(u["equipName"]?.s ?? "") \(fmtL(u["liters"]?.n ?? 0)) L",
                   fmtTime(u["time"]?.s ?? "") + " " + (u["plate"]?.s ?? "") + ((u["sourceOperator"]?.s ?? "").isEmpty ? "" : " · AI代录：\(u["sourceOperator"]?.s ?? "")")))
    }
    return rows.sorted { $0.0 > $1.0 }.prefix(10).map { ($0.1, $0.2) }
  }
}

struct RecordsView: View {
  @EnvironmentObject var store: Store
  @State var kind = 0
  @State var query = ""
  var body: some View {
    NavigationView {
      VStack(spacing: 0) {
        Picker("类型", selection: $kind) {
          Text("用油").tag(0)
          Text("进油").tag(1)
        }
        .pickerStyle(.segmented)
        .padding()
        List {
          if kind == 0 {
            ForEach(Array(filteredUsages.enumerated()), id: \.offset) { _, u in
              VStack(alignment: .leading, spacing: 2) {
                Text("\(u["equipName"]?.s ?? "") · \(fmtL(u["liters"]?.n ?? 0)) L").font(.body)
                Text(usageSub(u)).font(.footnote).foregroundColor(.secondary)
                if let note = u["note"]?.s, !note.isEmpty {
                  Text("备注：\(note)").font(.footnote).foregroundColor(.secondary)
                }
              }
            }
          } else {
            ForEach(Array(store.sortedDesc(store.refuels).enumerated()), id: \.offset) { _, r in
              VStack(alignment: .leading, spacing: 2) {
                Text("\((r["supplier"]?.s ?? "").isEmpty ? "供应商未填" : r["supplier"]?.s ?? "") · \(fmtL(r["liters"]?.n ?? 0)) L").font(.body)
                Text(refuelSub(r)).font(.footnote).foregroundColor(.secondary)
                if let note = r["note"]?.s, !note.isEmpty {
                  Text("备注：\(note)").font(.footnote).foregroundColor(.secondary)
                }
              }
            }
          }
          if (kind == 0 && filteredUsages.isEmpty) || (kind == 1 && store.refuels.isEmpty) {
            Text(store.hasKey ? "暂无记录" : "先到设置页填管理员密钥").foregroundColor(.secondary)
          }
        }
        .searchable(text: $query, prompt: "搜设备名或车牌")
      }
      .navigationTitle("记录")
      .toolbar {
        Button { Task { await store.refresh() } } label: { Image(systemName: "arrow.clockwise") }
          .disabled(store.busy || !store.hasKey)
      }
      .refreshable { await store.refresh() }
    }
  }
  var filteredUsages: [Row] {
    let q = query.trimmingCharacters(in: .whitespaces).lowercased()
    let all = store.sortedDesc(store.usages)
    if q.isEmpty { return all }
    return all.filter {
      ($0["equipName"]?.s ?? "").lowercased().contains(q) || ($0["plate"]?.s ?? "").lowercased().contains(q)
    }
  }
  func usageSub(_ u: Row) -> String {
    var parts = [fmtTime(u["time"]?.s ?? "")]
    if let c = u["category"]?.s, !c.isEmpty { parts.append(c) }
    if let p = u["plate"]?.s, !p.isEmpty { parts.append(p) }
    if let km = u["km"]?.n { parts.append("\(fmtL(km)) km") }
    if let h = u["hours"]?.n { parts.append("\(fmtL(h)) 小时") }
    if let op = u["sourceOperator"]?.s, !op.isEmpty { parts.append("AI代录：\(op)") }
    return parts.joined(separator: " · ")
  }
  func refuelSub(_ r: Row) -> String {
    var parts = [fmtTime(r["time"]?.s ?? "")]
    if let bol = r["bol"]?.s, !bol.isEmpty { parts.append("BOL \(bol)") }
    if let b = r["meterBefore"]?.n, let a = r["meterAfter"]?.n { parts.append("油表 \(fmtL(b)) → \(fmtL(a))") }
    if let op = r["sourceOperator"]?.s, !op.isEmpty { parts.append("AI代录：\(op)") }
    return parts.joined(separator: " · ")
  }
}

struct UsageFormView: View {
  @EnvironmentObject var store: Store
  @State var plate = ""
  @State var name = ""
  @State var category = "其他"
  @State var readingKind = 0
  @State var reading = ""
  @State var liters = ""
  @State var date = Date()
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
    NavigationView {
      Form {
        Section("设备（车牌与设备名至少填一个）") {
          TextField("搜已有设备（点选自动带车牌/机型）", text: $equipQuery)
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
          TextField("车牌（如 WAJ096，无车牌可空）", text: $plate)
            .autocorrectionDisabled().textInputAutocapitalization(.characters)
          TextField("设备名（无车牌设备必填）", text: $name)
          Picker("机型类别", selection: $category) {
            ForEach(CATEGORIES, id: \.self) { Text($0).tag($0) }
          }
        }
        Section("读数与升数") {
          Picker("读数类型", selection: $readingKind) {
            Text("公里数").tag(0)
            Text("工作小时").tag(1)
          }
          .pickerStyle(.segmented)
          TextField(readingKind == 0 ? "公里数读数（可空）" : "工作小时读数（可空）", text: $reading)
            .keyboardType(.decimalPad)
          TextField("用油升数 L（必填）", text: $liters)
            .keyboardType(.decimalPad)
          DatePicker("日期", selection: $date, displayedComponents: .date)
        }
        Section("其他（可空）") {
          TextField("用途", text: $purpose)
          TextField("备注", text: $note)
          Text("记录人 operator：\(store.operatorName)（固定）").font(.footnote).foregroundColor(.secondary)
        }
        Section {
          Button("核对后记入") { showConfirm = true }
            .disabled(!canSubmit)
          if !store.hasKey { Text("先到设置页填管理员密钥").font(.footnote).foregroundColor(.orange) }
          MsgBar()
        }
      }
      .navigationTitle("记用油")
      .confirmationDialog("写入前请核对", isPresented: $showConfirm, titleVisibility: .visible) {
        Button("确认无误，记入云端") {
          Task {
            let ok = await store.addUsage(
              plate: plate, name: name, category: category,
              km: readingKind == 0 ? readingVal : nil,
              hours: readingKind == 1 ? readingVal : nil,
              liters: litersVal ?? 0, date: date, handler: "", purpose: purpose, note: note)
            if ok { liters = ""; reading = "" }
          }
        }
        Button("再改改", role: .cancel) {}
      } message: {
        Text(confirmText)
      }
    }
  }
  var confirmText: String {
    let who = plate.trimmingCharacters(in: .whitespaces).isEmpty
      ? "设备：\(name)" : "车牌：\(plate.uppercased())\(name.isEmpty ? "" : "（\(name)）")"
    let read = reading.isEmpty ? "读数：未填" : "\(readingKind == 0 ? "公里数" : "工作小时")：\(reading)"
    return "\(who)\n机型：\(category)\n\(read)\n升数：\(liters) L\n日期：\(dayString(date))\n记录人：\(store.operatorName)"
  }
}

struct RefuelFormView: View {
  @EnvironmentObject var store: Store
  @State var liters = "18000"
  @State var supplier = ""
  @State var date = Date()
  @State var meterBefore = ""
  @State var meterAfter = ""
  @State var note = ""
  @State var showConfirm = false

  var litersVal: Double? { Double(liters.trimmingCharacters(in: .whitespaces)) }
  var canSubmit: Bool { store.hasKey && !store.busy && (litersVal ?? 0) > 0 }

  var body: some View {
    NavigationView {
      Form {
        Section("来油（进油）") {
          TextField("进油升数 L（缺省 18000）", text: $liters)
            .keyboardType(.decimalPad)
          TextField("供应商（可空）", text: $supplier)
          DatePicker("日期", selection: $date, displayedComponents: .date)
        }
        Section("油表码（可空）") {
          TextField("进油前油表码", text: $meterBefore).keyboardType(.decimalPad)
          TextField("进油后油表码", text: $meterAfter).keyboardType(.decimalPad)
          TextField("备注", text: $note)
          Text("记录人 operator：\(store.operatorName)（固定）").font(.footnote).foregroundColor(.secondary)
        }
        Section {
          Button("核对后记入") { showConfirm = true }
            .disabled(!canSubmit)
          if !store.hasKey { Text("先到设置页填管理员密钥").font(.footnote).foregroundColor(.orange) }
          MsgBar()
        }
      }
      .navigationTitle("记进油")
      .confirmationDialog("写入前请核对", isPresented: $showConfirm, titleVisibility: .visible) {
        Button("确认无误，记入云端") {
          Task {
            _ = await store.addRefuel(
              liters: litersVal ?? 0, date: date, supplier: supplier, note: note,
              meterBefore: meterBefore.isEmpty ? nil : Double(meterBefore),
              meterAfter: meterAfter.isEmpty ? nil : Double(meterAfter))
          }
        }
        Button("再改改", role: .cancel) {}
      } message: {
        Text("进油升数：\(liters) L\n供应商：\(supplier.isEmpty ? "未填" : supplier)\n日期：\(dayString(date))\n记录人：\(store.operatorName)\n记完剩余约 \(fmtL(store.remaining + (litersVal ?? 0))) L")
      }
    }
  }
}

struct SettingsView: View {
  @EnvironmentObject var store: Store
  @State var keyInput = ""
  @State var thresholdInput = ""
  var body: some View {
    NavigationView {
      Form {
        Section("管理员密钥") {
          Text(store.hasKey ? "状态：已保存（Keychain）" : "状态：未保存")
            .foregroundColor(store.hasKey ? .green : .orange)
          SecureField("输入管理员密钥（x-admin-key）", text: $keyInput)
            .autocorrectionDisabled().textInputAutocapitalization(.never)
          Button(store.hasKey ? "验证并更新密钥" : "验证并保存密钥") {
            Task {
              if await store.verifyAndSaveKey(keyInput) { keyInput = "" }
            }
          }
          .disabled(store.busy || keyInput.isEmpty)
          if store.hasKey {
            Button("清除密钥", role: .destructive) { store.clearKey() }
          }
          Text("密钥只存在本机 Keychain，不写进源码。注意：这是管理员密钥（x-admin-key），与同步口令不是同一把。")
            .font(.footnote).foregroundColor(.secondary)
        }
        Section("低油预警值") {
          HStack {
            TextField("预警值 L", text: $thresholdInput).keyboardType(.decimalPad)
            Button("保存") {
              if let v = Double(thresholdInput) { store.setThreshold(v); store.msg = "预警值已保存（只存本机）" }
            }
          }
          Text("当前预警值 \(fmtL(store.threshold)) L（服务端缺省 5000 L）。剩余不高于此值时首页标红预警。")
            .font(.footnote).foregroundColor(.secondary)
        }
        Section("云端") {
          Button("立即刷新云端数据") { Task { await store.refresh() } }
            .disabled(store.busy || !store.hasKey)
          MsgBar()
          Text("油管家 iOS 原生核心版 v1.0：剩余/预警、记录列表、记用油、记进油。校准/删除/定机型/导出仍走原 App。")
            .font(.footnote).foregroundColor(.secondary)
        }
      }
      .navigationTitle("设置")
      .onAppear { thresholdInput = fmtL(store.threshold).replacingOccurrences(of: ",", with: "") }
    }
  }
}
