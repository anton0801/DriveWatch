import UIKit
import FirebaseCore
import FirebaseMessaging
import AppTrackingTransparency
import UserNotifications
import AppsFlyerLib

final class AppDelegate: UIResponder, UIApplicationDelegate {
    
    private let subscriberHub = LifecycleSubscriberHub()
    
    private lazy var firebaseSubscriber = FirebaseLifecycleSubscriber()
    private lazy var messagingSubscriber = MessagingLifecycleSubscriber(host: self)
    private lazy var notificationsSubscriber = NotificationsLifecycleSubscriber(host: self)
    private lazy var appsFlyerSubscriber = AppsFlyerLifecycleSubscriber(host: self)
    private lazy var fusionSubscriber = FusionLifecycleSubscriber()
    private lazy var pushHarvesterSubscriber = PushHarvesterSubscriber()
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        
        subscriberHub.add(firebaseSubscriber)
        subscriberHub.add(messagingSubscriber)
        subscriberHub.add(notificationsSubscriber)
        subscriberHub.add(appsFlyerSubscriber)
        subscriberHub.add(fusionSubscriber)
        subscriberHub.add(pushHarvesterSubscriber)
        
        subscriberHub.broadcast(.launched)
        
        if let remote = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
            pushHarvesterSubscriber.handlePayload(remote)
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onActivation),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        
        return true
    }
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Messaging.messaging().apnsToken = deviceToken
    }
    
    @objc private func onActivation() {
        subscriberHub.broadcast(.activated)
    }
}

extension AppDelegate: MessagingDelegate {
    func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        messaging.token { token, err in
            guard err == nil, let t = token else { return }
            UserDefaults.standard.set(t, forKey: CockpitDictKey.fcm)
            UserDefaults.standard.set(t, forKey: CockpitDictKey.push)
            UserDefaults(suiteName: CockpitGlossary.suiteCockpit)?.set(t, forKey: "shared_fcm")
        }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        pushHarvesterSubscriber.handlePayload(notification.request.content.userInfo)
        completionHandler([.banner, .sound, .badge])
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        pushHarvesterSubscriber.handlePayload(response.notification.request.content.userInfo)
        completionHandler()
    }
    
    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        pushHarvesterSubscriber.handlePayload(userInfo)
        completionHandler(.newData)
    }
}

extension AppDelegate: AppsFlyerLibDelegate, DeepLinkDelegate {
    func onConversionDataSuccess(_ data: [AnyHashable: Any]) {
        fusionSubscriber.acceptOdometer(data)
    }
    
    func onConversionDataFail(_ error: Error) {
        fusionSubscriber.acceptOdometer([
            "error": true,
            "error_desc": error.localizedDescription
        ])
    }
    
    func didResolveDeepLink(_ result: DeepLinkResult) {
        guard case .found = result.status, let link = result.deepLink else { return }
        fusionSubscriber.acceptRoutes(link.clickEvent)
    }
}

enum LifecycleEvent {
    case launched
    case activated
}

protocol LifecycleSubscriber: AnyObject {
    func receive(_ event: LifecycleEvent)
}

final class LifecycleSubscriberHub {
    private var subscribers: [LifecycleSubscriber] = []
    
    func add(_ subscriber: LifecycleSubscriber) {
        subscribers.append(subscriber)
    }
    
    func broadcast(_ event: LifecycleEvent) {
        for sub in subscribers {
            sub.receive(event)
        }
    }
}

final class FirebaseLifecycleSubscriber: LifecycleSubscriber {
    func receive(_ event: LifecycleEvent) {
        switch event {
        case .launched:
            FirebaseApp.configure()
        case .activated:
            break
        }
    }
}

final class MessagingLifecycleSubscriber: LifecycleSubscriber {
    private weak var host: MessagingDelegate?
    
    init(host: MessagingDelegate) {
        self.host = host
    }
    
    func receive(_ event: LifecycleEvent) {
        switch event {
        case .launched:
            Messaging.messaging().delegate = host
            UIApplication.shared.registerForRemoteNotifications()
        case .activated:
            break
        }
    }
}

final class NotificationsLifecycleSubscriber: LifecycleSubscriber {
    private weak var host: UNUserNotificationCenterDelegate?
    
    init(host: UNUserNotificationCenterDelegate) {
        self.host = host
    }
    
    func receive(_ event: LifecycleEvent) {
        switch event {
        case .launched:
            UNUserNotificationCenter.current().delegate = host
        case .activated:
            break
        }
    }
}

final class AppsFlyerLifecycleSubscriber: LifecycleSubscriber {
    private weak var attDelegate: AppsFlyerLibDelegate?
    private weak var linkDelegate: DeepLinkDelegate?
    
    init(host: AppDelegate) {
        self.attDelegate = host
        self.linkDelegate = host
    }
    
    func receive(_ event: LifecycleEvent) {
        switch event {
        case .launched:
            let sdk = AppsFlyerLib.shared()
            sdk.appsFlyerDevKey = CockpitGlossary.trackerKey
            sdk.appleAppID = CockpitGlossary.appCode
            sdk.delegate = attDelegate
            sdk.deepLinkDelegate = linkDelegate
            sdk.isDebug = false
        case .activated:
            startAttribution()
        }
    }
    
    private func startAttribution() {
        if #available(iOS 14, *) {
            AppsFlyerLib.shared().waitForATTUserAuthorization(timeoutInterval: 60)
            ATTrackingManager.requestTrackingAuthorization { status in
                DispatchQueue.main.async {
                    AppsFlyerLib.shared().start()
                    UserDefaults.standard.set(status.rawValue, forKey: "att_status")
                }
            }
        } else {
            AppsFlyerLib.shared().start()
        }
    }
}

final class FusionLifecycleSubscriber: LifecycleSubscriber {
    
    private var odometerBuffer: [AnyHashable: Any] = [:]
    private var routesBuffer: [AnyHashable: Any] = [:]
    private var fuseTimer: Timer?
    
    func receive(_ event: LifecycleEvent) {
        // Fusion не реагирует на lifecycle events напрямую
    }
    
    func acceptOdometer(_ data: [AnyHashable: Any]) {
        odometerBuffer = data
        scheduleFuse()
        if !routesBuffer.isEmpty { performFuse() }
    }
    
    func acceptRoutes(_ data: [AnyHashable: Any]) {
        guard !UserDefaults.standard.bool(forKey: CockpitDictKey.primed) else { return }
        routesBuffer = data
        NotificationCenter.default.post(
            name: .deeplinksArrived,
            object: nil,
            userInfo: ["deeplinksData": data]
        )
        fuseTimer?.invalidate()
        if !odometerBuffer.isEmpty { performFuse() }
    }
    
    private func scheduleFuse() {
        fuseTimer?.invalidate()
        fuseTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            self?.performFuse()
        }
    }
    
    private func performFuse() {
        var combined = odometerBuffer
        for (k, v) in routesBuffer {
            let prefixed = "deep_\(k)"
            if combined[prefixed] == nil {
                combined[prefixed] = v
            }
        }
        NotificationCenter.default.post(
            name: .attributionArrived,
            object: nil,
            userInfo: ["conversionData": combined]
        )
    }
}

final class PushHarvesterSubscriber: LifecycleSubscriber {
    
    func receive(_ event: LifecycleEvent) {
    }
    
    func handlePayload(_ payload: [AnyHashable: Any]) {
        guard let url = harvest(payload) else { return }
        UserDefaults.standard.set(url, forKey: CockpitDictKey.pushURL)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
            NotificationCenter.default.post(
                name: .pushURLTriggered,
                object: nil,
                userInfo: ["temp_url": url]
            )
        }
    }
    
    private func harvest(_ payload: [AnyHashable: Any]) -> String? {
        if let direct = payload["url"] as? String { return direct }
        if let nested = payload["data"] as? [String: Any],
           let url = nested["url"] as? String { return url }
        if let aps = payload["aps"] as? [String: Any],
           let nested = aps["data"] as? [String: Any],
           let url = nested["url"] as? String { return url }
        if let custom = payload["custom"] as? [String: Any],
           let url = custom["target_url"] as? String { return url }
        return nil
    }
}
