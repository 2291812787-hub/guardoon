import Foundation
import ManagedSettings

/// 屏蔽页上的按钮回调。
///
/// 关键事实（查过官方文档，别再凭记忆写）：
/// - 这个类在 **ManagedSettings** 框架里，不在 ManagedSettingsUI 里
/// - 参数类型是 **Token**（ApplicationToken / ActivityCategoryToken / WebDomainToken），不是 Application/WebDomain
/// - 返回值 .none 表示「不处理，让系统关掉」，.close 表示「关掉被屏蔽的 App」
///
/// 限制：扩展不能直接改主 App 的状态，只能经 App Group 写标记，
/// 由下一次主 App 启动时读取并处理。所以在扩展里我们只做「记账 + 让系统关掉」。
final class ShieldAction: ShieldActionDelegate {

    override func handle(action: ShieldAction,
                         for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }

    override func handle(action: ShieldAction,
                         for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }

    override func handle(action: ShieldAction,
                         for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }

    private func respond(_ action: ShieldAction,
                         _ completionHandler: @escaping (ShieldActionResponse) -> Void) {
        switch action {
        case .primaryButtonPressed:
            // 「临时打开」：记一笔放行，然后让系统关掉这个 App。
            // 主 App 下次醒来会读到 grant，把 shield 撤掉。
            if let hit = Store.load().blockingNow() {
                Store.lastUnlockAt = Date()
                Store.grant(minutes: hit.rule.unlockGrantMinutes)
            }
            completionHandler(.close)
        case .secondaryButtonPressed,
             .firstSecondarySubmenuItemPressed,
             .secondSecondarySubmenuItemPressed,
             .thirdSecondarySubmenuItemPressed:
            completionHandler(.close)
        @unknown default:
            completionHandler(.close)
        }
    }
}