import Foundation
import ManagedSettings

/// 屏蔽页上的按钮回调。
///
/// 真实签名（来自 CI 编译器报错里打印的 SDK 声明，别再凭记忆写）：
///   open func handle(action: ShieldAction, for application: Token<Application>, completionHandler: @escaping (ShieldActionResponse) -> Void)
///   open func handle(action: ShieldAction, for category: Token<ActivityCategory>, completionHandler: ...)
///   open func handle(action: ShieldAction, for webDomain: Token<WebDomain>, completionHandler: ...)
///
/// 注意第二个参数的外部标签就是 application / category / webDomain，
/// 不是统一的 `for _`。写错就报 "does not override any method from its superclass"。
final class ShieldAction: ShieldActionDelegate {

    override func handle(action: ShieldAction,
                         for application: Token<Application>,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }

    override func handle(action: ShieldAction,
                         for category: Token<ActivityCategory>,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }

    override func handle(action: ShieldAction,
                         for webDomain: Token<WebDomain>,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }

    private func respond(_ action: ShieldAction,
                         _ completionHandler: @escaping (ShieldActionResponse) -> Void) {
        switch action {
        case .primaryButtonPressed:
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