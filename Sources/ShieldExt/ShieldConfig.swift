import ManagedSettings
import ManagedSettingsUI
import UIKit

final class ShieldConfig: ShieldConfigurationDataSource {

    private func hit() -> (Config, Rule, TimeWindow, AppGroup)? {
        let cfg = Store.load()
        guard let h = cfg.blockingNow() else { return nil }
        return (cfg, h.rule, h.window, h.group)
    }

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        build()
    }

    override func configuration(shielding application: Application,
                                in category: ActivityCategory) -> ShieldConfiguration {
        build()
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        build()
    }

    override func configuration(shielding webDomain: WebDomain,
                                in category: ActivityCategory) -> ShieldConfiguration {
        build()
    }

    private func build() -> ShieldConfiguration {
        guard let (_, rule, window, group) = hit() else {
            return ShieldConfiguration(
                backgroundBlurStyle: .systemThickMaterial,
                title: ShieldConfiguration.Label(text: "刚才那段时间已经过去了", color: .label),
                subtitle: ShieldConfiguration.Label(text: "现在可以正常使用。", color: .secondaryLabel),
                primaryButtonLabel: ShieldConfiguration.Label(text: "知道了", color: .label)
            )
        }

        let secondsLeft = Int(Date().timeIntervalSince1970) // 仅用于冷却判断
        _ = secondsLeft

        var subtitle = "「\(group.name)」在 \(window.label) 期间不可使用。"
        if let last = Store.lastUnlockAt {
            let cooldown = TimeInterval(rule.unlockCooldownSeconds)
            let remaining = Int(cooldown - Date().timeIntervalSince(last))
            if remaining > 0 {
                subtitle = "还要等 \(remaining) 秒才能临时打开。\n「\(group.name)」在 \(window.label) 期间受限。"
            } else if rule.unlockCooldownSeconds > 0 {
                subtitle = "可以临时打开 \(rule.unlockGrantMinutes) 分钟。\n「\(group.name)」在 \(window.label) 期间受限。"
            }
        } else if rule.unlockCooldownSeconds > 0 {
            subtitle = "可以临时打开 \(rule.unlockGrantMinutes) 分钟。\n「\(group.name)」在 \(window.label) 期间受限。"
        }

        // 只在「冷却已过 + 允许临时解锁」的时候给主按钮
        let canUnlock: Bool = {
            guard rule.unlockCooldownSeconds > 0 else { return false }
            guard let last = Store.lastUnlockAt else { return true }
            return Date().timeIntervalSince(last) >= TimeInterval(rule.unlockCooldownSeconds)
        }()

        return ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterial,
            title: ShieldConfiguration.Label(text: "现在是专注时间", color: .label),
            subtitle: ShieldConfiguration.Label(text: subtitle, color: .secondaryLabel),
            primaryButtonLabel: canUnlock
                ? ShieldConfiguration.Label(text: "临时打开 \(rule.unlockGrantMinutes) 分钟", color: .systemBlue)
                : nil,
            secondaryButtonLabel: ShieldConfiguration.Label(text: "回去做事", color: .secondaryLabel)
        )
    }
}