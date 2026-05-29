import Foundation
import UIKit
import UserNotifications

protocol ConsentGateway {
    func solicitConsent() async -> Bool
    func enablePushReceiver()
}

final class NotificationConsentGateway: ConsentGateway {
    
    func solicitConsent() async -> Bool {
        await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            let onceGuard = OnceGuard()
            UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            ) { granted, error in
                DispatchQueue.main.async {
                    guard onceGuard.tryUse() else { return }
                    continuation.resume(returning: granted)
                }
            }
        }
    }
    
    func enablePushReceiver() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
}

final class OnceGuard {
    private var used = false
    private let lock = NSLock()
    
    func tryUse() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard !used else { return false }
        used = true
        return true
    }
}
