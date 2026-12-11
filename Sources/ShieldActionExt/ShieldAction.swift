import ManagedSettings
import ManagedSettingsUI
import Foundation

/// 屏蔽页上的按钮回调。
/// 关键限制：iOS 不允许 ShieldConfiguration 扩展自己改状态——必须通过 ShieldActionDelegate，
/// 而且返回值只能是 .close（把 App 关回去）或 .none（不处理）。
final class ShieldAction: ShieldActionDelegate {

    override func handle(action: ShieldAction,
                         for application: Application,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }

    override func handle(action: ShieldAction,
                         for webDomain: WebDomain,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }

    override func handle(action: ShieldAction,
                         for category: ActivityCategory,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }

    private func respond(_ action: ShieldAction,
                         _ completionHandler: @escaping (ShieldActionResponse) -> Void) {
        switch action {
        case .primaryButtonPressed:
            // 「临时打开」：给一段放行时间，然后把屏蔽撤掉
            if let hit = Store.load().blockingNow() {
                Store.lastUnlockAt = Date()
                Store.grant(minutes: hit.rule.unlockGrantMinutes)
                Store.clearShield()
            }
            completionHandler(.close)
        case .secondaryButtonPressed:
            // 「回去做事」：关掉 App，屏蔽保持
            completionHandler(.close)
        @unknown default:
            completionHandler(.close)
        }
    }
}