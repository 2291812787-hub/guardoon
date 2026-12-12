//
//  ShieldAction.swift
//  Guardoon
//
//  ShieldActionDelegate implementation for the shield extension.
//  Only the `ApplicationToken` variant is implemented because that's
//  what the system actually calls when an app is shielded.
//  Adding overrides for other token types results in
//  "method does not override any method from its superclass".
//

import ManagedSettings
import Foundation

final class ShieldAction: ShieldActionDelegate {
    
    override func handle(action: ShieldAction,
                         for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completionHandler)
    }
    
    private func respond(_ action: ShieldAction,
                         _ completionHandler: @escaping (ShieldActionResponse) -> Void) {
        switch action {
        case ShieldAction.primaryButtonPressed:
            if let hit = Store.load().blockingNow() {
                Store.lastUnlockAt = Date()
                Store.grant(minutes: hit.rule.unlockGrantMinutes)
            }
            completionHandler(.close)
            
        case ShieldAction.secondaryButtonPressed,
             ShieldAction.firstSecondarySubmenuItemPressed,
             ShieldAction.secondSecondarySubmenuItemPressed,
             ShieldAction.thirdSecondarySubmenuItemPressed:
            completionHandler(.close)
            
        @unknown default:
            completionHandler(.close)
        }
    }
}
