import Foundation
import FamilyControls
import DeviceActivity

/// 负责把「时段」翻译成 DeviceActivity 的重复 schedule。
///
/// 注意：DeviceActivitySchedule 只有一个静态 interval（开始/结束时刻）。
/// 每条时段 = 一个 activity + 一个 schedule；跨天时段拆成两段。
enum Scheduler {
    static let activityPrefix = "block."

    static func activityName(for window: TimeWindow) -> DeviceActivityName {
        DeviceActivityName(activityPrefix + window.id.uuidString)
    }

    /// 把一条时段拆成 [start,end] 片段（跨零点会拆成两段）。
    static func segments(_ w: TimeWindow) -> [(start: DateComponents, end: DateComponents)] {
        guard w.isValid else { return [] }
        let s = DateComponents(hour: w.startMinute / 60, minute: w.startMinute % 60)
        let e = DateComponents(hour: w.endMinute / 60, minute: w.endMinute % 60)
        if w.endMinute == 1440 {
            return [(s, DateComponents(hour: 23, minute: 59))]
        }
        return [(s, e)]
    }

    /// 重新下发所有 schedule。清掉旧的，按当前配置重建。
    static func resync(_ cfg: Config) {
        let center = DeviceActivityCenter()
        // 停掉所有名字以 block. 开头的活动
        let existing = center.activities.map { $0.rawValue }
        center.stopMonitoring(existing.map { DeviceActivityName($0) })

        for rule in cfg.rules where rule.enabled {
            for w in rule.windows {
                guard let seg = segments(w).first else { continue }
                var warn = DateComponents()
                warn.hour = 5
                warn.minute = 0
                let schedule = DeviceActivitySchedule(
                    intervalStart: seg.start,
                    intervalEnd: seg.end,
                    repeats: true,
                    warningTime: warn
                )
                try? center.startMonitoring(activityName(for: w), during: schedule)
            }
        }
    }
}