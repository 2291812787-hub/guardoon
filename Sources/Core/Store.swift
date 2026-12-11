import Foundation
import FamilyControls
import ManagedSettings

/// 配置读写。主 App 和两个扩展都通过 App Group 共享同一份 JSON。
enum Store {
    static let suite = "group.top.webchangming.focusguard"
    static let configKey = "config.v1"
    static let lastUnlockKey = "lastUnlockAt.v1"
    static let grantUntilKey = "grantUntil.v1"
    static let shieldGroupKey = "shieldGroup.v1"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: suite) ?? .standard
    }

    static func load() -> Config {
        guard let d = defaults.data(forKey: configKey),
              let c = try? JSONDecoder().decode(Config.self, from: d) else {
            return Config()
        }
        return c
    }

    static func save(_ c: Config) {
        if let d = try? JSONEncoder().encode(c) {
            defaults.set(d, forKey: configKey)
        }
    }

    // MARK: - 临时放行

    static var grantUntil: Date? {
        get { defaults.object(forKey: grantUntilKey).map { Date(timeIntervalSince1970: $0 as! TimeInterval) } }
        set { defaults.set(newValue?.timeIntervalSince1970, forKey: grantUntilKey) }
    }

    static var lastUnlockAt: Date? {
        get { defaults.object(forKey: lastUnlockKey).map { Date(timeIntervalSince1970: $0 as! TimeInterval) } }
        set { defaults.set(newValue?.timeIntervalSince1970, forKey: lastUnlockKey) }
    }

    static func isGranted(now: Date = Date()) -> Bool {
        guard let g = grantUntil else { return false }
        return g > now
    }

    static func grant(minutes: Int) {
        grantUntil = Date().addingTimeInterval(TimeInterval(minutes * 60))
    }

    // MARK: - 屏蔽

    /// 当前该屏蔽哪些 App（取第一条命中的规则）。
    static func applyShield(now: Date = Date()) {
        let store = ManagedSettingsStore()
        let cfg = load()
        guard let hit = cfg.blockingNow(now) else {
            clearShield()
            return
        }
        if hit.rule.dailyLimitMinutes > 0 { /* 额度逻辑在 MonitorExt 里另算，此处只管时段 */ }
        guard !isGranted(now: now) else {
            clearShield()
            return
        }
        store.shield.applications = hit.group.selection.applicationTokens.isEmpty
            ? nil : hit.group.selection.applicationTokens
        if hit.group.selection.categoryTokens.isEmpty {
            store.shield.applicationCategories = nil
        } else {
            store.shield.applicationCategories = .specific(
                hit.group.selection.categoryTokens,
                except: hit.group.selection.applicationTokens
            )
        }
        store.shield.webDomains = hit.group.selection.webDomainTokens.isEmpty
            ? nil : hit.group.selection.webDomainTokens
        defaults.set(hit.group.id.uuidString, forKey: shieldGroupKey)
    }

    static func clearShield() {
        let store = ManagedSettingsStore()
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        defaults.removeObject(forKey: shieldGroupKey)
    }
}