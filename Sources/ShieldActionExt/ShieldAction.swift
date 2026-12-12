import Foundation
import ManagedSettings

final class ShieldAction: ShieldActionDelegate {

    override func handle(action: ShieldAction,
                         for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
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