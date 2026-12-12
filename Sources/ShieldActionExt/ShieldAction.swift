//
//  ShieldAction.swift
//  Guardoon
//
//  ShieldActionDelegate implementation for the shield extension.
//  The system only calls the WebDomainToken variant, so that's what we implement.
//

import ManagedSettings
import Foundation

final class ShieldAction: ShieldActionDelegate {
    
    override func handle(action: ShieldAction,
                         for webDomain: WebDomainToken,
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
