//
//  ShieldAction.swift
//  Guardoon
//
//  ShieldActionDelegate implementation for the shield extension.
//  ShieldActionDelegate is a protocol, not a class, so we conform to it
//  without using 'override'. The system calls the WebDomainToken variant.
//

import ManagedSettings
import Foundation

final class ShieldAction: ShieldActionDelegate {
    
    func handle(action: ShieldAction,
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
