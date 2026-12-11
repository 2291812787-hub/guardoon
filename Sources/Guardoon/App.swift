import SwiftUI
import FamilyControls
import ManagedSettings
import DeviceActivity

@main
struct GuardoonApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @StateObject private var vm = AppModel()
    @State private var authorized = false

    var body: some View {
        NavigationStack {
            Group {
                if !authorized {
                    VStack(spacing: 20) {
                        Image(systemName: "hand.raised.slash")
                            .font(.system(size: 56))
                        Text("先授权").font(.title2.bold())
                        Text("守时需要「屏幕使用时间」权限，才能知道你什么时候在用哪些 App。\n数据不会离开这台手机。")
                            .font(.footnote).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center).padding(.horizontal, 40)
                        Button("允许限制") { Task { await request() } }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    TabView {
                        RulesView().tabItem { Label("时段", systemImage: "clock") }
                        GroupsView().tabItem { Label("分组", systemImage: "square.grid.2x2") }
                        SettingsView().tabItem { Label("设置", systemImage: "gearshape") }
                    }
                }
            }
            .environmentObject(vm)
            .task { authorized = AuthorizationCenter.shared.authorizationStatus == .approved }
        }
    }

    private func request() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            authorized = AuthorizationCenter.shared.authorizationStatus == .approved
            Scheduler.resync(vm.config)
        } catch {
            authorized = false
        }
    }
}

// MARK: - 列表

struct RulesView: View {
    @EnvironmentObject var vm: AppModel
    @State private var editing: Rule?

    var body: some View {
        List {
            Section {
                if vm.config.rules.isEmpty {
                    Text("还没有任何时段。点右上角加一条，比如 19:00–20:00。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            ForEach($vm.config.rules) { $rule in
                Button {
                    editing = rule
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(vm.groupName(rule.groupID)).font(.headline)
                            Spacer()
                            Text(rule.enabled ? "生效" : "停用")
                                .font(.caption)
                                .foregroundStyle(rule.enabled ? .green : .secondary)
                        }
                        Text(rule.windows.map(\.label).joined(separator: "  "))
                            .font(.subheadline).foregroundStyle(.secondary)
                        if rule.dailyLimitMinutes > 0 {
                            Text("日额度 \(rule.dailyLimitMinutes) 分钟").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .onDelete { idx in
                vm.config.rules.remove(atOffsets: idx)
                vm.save()
            }
        }
        .navigationTitle("时段")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { newRule() } label: { Image(systemName: "plus") }
            }
        }
        .sheet(item: $editing) { rule in
            RuleEditor(rule: rule)
                .environmentObject(vm)
        }
    }

    private func newRule() {
        guard let g = vm.config.groups.first else { return }
        var r = Rule(groupID: g.id, windows: [])
        r.windows = [TimeWindow(startMinute: 19 * 60, endMinute: 20 * 60)]
        vm.config.rules.append(r)
        vm.save()
    }
}

struct GroupsView: View {
    @EnvironmentObject var vm: AppModel
    @State private var picking: AppGroup?

    var body: some View {
        List {
            ForEach($vm.config.groups) { $g in
                Button {
                    picking = g
                } label: {
                    VStack(alignment: .leading) {
                        Text(g.name).font(.headline)
                        Text("已选 \(g.selection.applicationTokens.count) 个 App、\(g.selection.categoryTokens.count) 个分类")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .onDelete { idx in
                vm.config.groups.remove(atOffsets: idx)
                vm.save()
            }
        }
        .navigationTitle("分组")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    var g = AppGroup(name: "新分组", selection: FamilyActivitySelection())
                    vm.config.groups.append(g)
                    vm.save()
                    picking = g
                } label: { Image(systemName: "plus") }
            }
        }
        .sheet(item: $picking) { g in
            GroupEditor(group: g).environmentObject(vm)
        }
    }
}

struct GroupEditor: View {
    @EnvironmentObject var vm: AppModel
    @State var group: AppGroup
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                TextField("名字", text: $group.name)
                FamilyActivityPicker(selection: $group.selection)
                    .frame(minHeight: 380)
            }
            .navigationTitle("分组")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { vm.upsert(group); dismiss() }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}

struct RuleEditor: View {
    @EnvironmentObject var vm: AppModel
    @State var rule: Rule
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("作用分组") {
                    Picker("分组", selection: $rule.groupID) {
                        ForEach(vm.config.groups) { g in
                            Text(g.name).tag(g.id)
                        }
                    }
                }
                Section("禁止时段") {
                    ForEach($rule.windows) { $w in
                        Stepper(
                            "\(w.label)",
                            onIncrement: { w.endMinute = min(w.endMinute + 15, 1440) },
                            onDecrement: { w.startMinute = max(w.startMinute - 15, 0) }
                        )
                    }
                    .onDelete { idx in rule.windows.remove(atOffsets: idx) }
                    Button("加一段") {
                        rule.windows.append(TimeWindow(startMinute: 60, endMinute: 120))
                    }
                }
                Section("附加（可选）") {
                    Stepper("日额度：\(rule.dailyLimitMinutes) 分钟",
                            value: $rule.dailyLimitMinutes, in: 0...720, step: 15)
                    Stepper("解锁冷却：\(rule.unlockCooldownSeconds) 秒",
                            value: $rule.unlockCooldownSeconds, in: 0...600, step: 30)
                    Stepper("放行时长：\(rule.unlockGrantMinutes) 分钟",
                            value: $rule.unlockGrantMinutes, in: 0...60, step: 1)
                }
                Toggle("启用", isOn: $rule.enabled)
            }
            .navigationTitle("时段规则")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { vm.upsert(rule); dismiss() }
                }
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var vm: AppModel
    var body: some View {
        List {
            Section("状态") {
                Text("此刻：" + vm.nowLabel())
                Text("临时放行至：" + vm.grantLabel())
            }
            Section {
                Button("立即重新下发时段") { Scheduler.resync(vm.config) }
                Button("解除屏蔽") { Store.clearShield() }
            }
            Section("说明") {
                Text("数据只在本机。App 名字和图标苹果不提供给第三方，所以只能按分组管理。")
                    .font(.footnote)
            }
        }
        .navigationTitle("设置")
    }
}

// MARK: - 模型

final class AppModel: ObservableObject {
    @Published var config: Config

    init() { config = Store.load() }

    func save() {
        Store.save(config)
        Scheduler.resync(config)
        Store.applyShield()
    }

    func upsert(_ g: AppGroup) {
        if let i = config.groups.firstIndex(where: { $0.id == g.id }) { config.groups[i] = g }
        save()
    }

    func upsert(_ r: Rule) {
        if let i = config.rules.firstIndex(where: { $0.id == r.id }) { config.rules[i] = r }
        save()
    }

    func groupName(_ id: UUID) -> String {
        config.group(id)?.name ?? "未分组"
    }

    func nowLabel() -> String {
        guard let h = config.blockingNow() else { return "不限制" }
        return "\(h.group.name) · \(h.window.label)"
    }

    func grantLabel() -> String {
        guard let g = Store.grantUntil, g > Date() else { return "无" }
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"
        return f.string(from: g)
    }
}