import Foundation
import FamilyControls
import DeviceActivity

/// 一个「组」：朋友选中的一批 App（苹果只给不透明 token，我们拿不到名字）。
struct AppGroup: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var selection: FamilyActivitySelection

    enum CodingKeys: String, CodingKey { case id, name, selection }

    init(id: UUID = UUID(), name: String, selection: FamilyActivitySelection) {
        self.id = id
        self.name = name
        self.selection = selection
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        let data = try c.decode(Data.self, forKey: .selection)
        selection = (try? JSONDecoder().decode(FamilyActivitySelection.self, from: data))
            ?? FamilyActivitySelection()
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(JSONEncoder().encode(selection), forKey: .selection)
    }
}

/// 一条「时段」。start/end 是当天分钟数（0...1440）。
/// enabledDays 用 1=周日 ... 7=周六（Calendar 的 weekday）。
struct TimeWindow: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var startMinute: Int
    var endMinute: Int
    /// 空数组 = 每天都生效
    var weekdays: Set<Int> = []

    var isValid: Bool { startMinute < endMinute && endMinute <= 1440 }

    var label: String {
        String(format: "%02d:%02d – %02d:%02d", startMinute / 60, startMinute % 60,
               endMinute / 60, endMinute % 60)
    }
}

/// 一条规则：某组 App 在哪些时段不许开。
/// 这是产品的核心：时段封锁。额度是附加项，默认关闭。
struct Rule: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var groupID: UUID
    var windows: [TimeWindow]
    /// 可选日额度（分钟）。0 = 不启用额度，只看时段。
    var dailyLimitMinutes: Int = 0
    /// 弹出屏蔽页后允许「等 N 秒再开一次」。0 = 完全不给临时解锁。
    var unlockCooldownSeconds: Int = 60
    /// 解锁后放行多久（分钟）。
    var unlockGrantMinutes: Int = 5
    var enabled: Bool = true
}

/// 全部配置，存 UserDefaults + App Group 共享给扩展。
struct Config: Codable, Equatable {
    var groups: [AppGroup] = []
    var rules: [Rule] = []

    func group(_ id: UUID) -> AppGroup? { groups.first { $0.id == id } }

    /// 判断此刻是否处于封锁状态，以及在哪个时段。
    func blockingNow(_ date: Date = Date(), calendar: Calendar = .current) -> (rule: Rule, window: TimeWindow, group: AppGroup)? {
        let comps = calendar.dateComponents([.hour, .minute, .weekday], from: date)
        let minute = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
        let weekday = comps.weekday ?? 1
        for rule in rules where rule.enabled {
            guard let g = group(rule.groupID) else { continue }
            for w in rule.windows where w.isValid {
                if !w.weekdays.isEmpty && !w.weekdays.contains(weekday) { continue }
                if minute >= w.startMinute && minute < w.endMinute {
                    return (rule, w, g)
                }
            }
        }
        return nil
    }

    /// 距离下一次状态切换还有多少秒 —— 扩展据此安排下一轮 schedule。
    func secondsUntilNextChange(from date: Date = Date(), calendar: Calendar = .current) -> Int {
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        let minute = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
        var offsets: [Int] = [1440]
        for rule in rules where rule.enabled {
            for w in rule.windows where w.isValid {
                for edge in [w.startMinute, w.endMinute] {
                    let d = edge - minute
                    if d > 0 { offsets.append(d) }
                }
            }
        }
        let next = offsets.min() ?? 1440
        return max(next, 1) * 60
    }
}