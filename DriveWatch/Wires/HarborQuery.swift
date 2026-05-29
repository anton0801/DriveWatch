import Foundation
import AppsFlyerLib
import FirebaseCore
import FirebaseMessaging
import WebKit

protocol HarborQuery {
    func solicit(seed: [String: Any]) async throws -> String
}

final class HTTPHarborQuery: HarborQuery {
    
    private let session: URLSession
    private let cooldowns: [Double] = [96.0, 192.0, 384.0]
    
    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }
    
    private var browserAgent: String = WKWebView().value(forKey: "userAgent") as? String ?? ""
    
    func solicit(seed: [String: Any]) async throws -> String {
        guard let endpoint = URL(string: CockpitGlossary.backendHarbor) else {
            throw CockpitFault.soft(FaultID.telemetryGarbled, stage: "harbor.url")
        }
        
        var body: [String: Any] = seed
        body["os"] = "iOS"
        body["af_id"] = AppsFlyerLib.shared().getAppsFlyerUID()
        body["bundle_id"] = Bundle.main.bundleIdentifier ?? ""
        body["firebase_project_id"] = FirebaseApp.app()?.options.gcmSenderID
        body["store_id"] = "id\(CockpitGlossary.appCode)"
        body["push_token"] = UserDefaults.standard.string(forKey: CockpitDictKey.push)
            ?? Messaging.messaging().fcmToken
        body["locale"] = Locale.preferredLanguages.first?.prefix(2).uppercased() ?? "EN"
        
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(browserAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        var lastFault: Error?
        
        for (idx, cooldown) in cooldowns.enumerated() {
            do {
                return try await fireOnce(request)
            } catch let fault as CockpitFault {
                if fault.isDenial {
                    throw fault
                }
                lastFault = fault
                if idx < cooldowns.count - 1 {
                    try await Task.sleep(nanoseconds: UInt64(cooldown * 1_000_000_000))
                }
            } catch let throttle as ThrottleInfo {
                try await Task.sleep(nanoseconds: UInt64(throttle.retryAfterSeconds * 1_000_000_000))
                continue
            } catch {
                lastFault = error
                if idx < cooldowns.count - 1 {
                    try await Task.sleep(nanoseconds: UInt64(cooldown * 1_000_000_000))
                }
            }
        }
        
        if let lastFault = lastFault {
            throw lastFault
        }
        throw CockpitFault.network(FaultID.engineStalled, stage: "harbor.exhausted")
    }
    
    private func fireOnce(_ request: URLRequest) async throws -> String {
        let (data, response) = try await session.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw CockpitFault.network(FaultID.engineStalled, stage: "harbor.response")
        }
        
        if http.statusCode == 404 {
            throw CockpitFault.denial(FaultID.dashBlocked404, stage: "harbor.404")
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CockpitFault.soft(FaultID.telemetryGarbled, stage: "harbor.json")
        }
        
        guard let ok = json["ok"] as? Bool else {
            throw CockpitFault.soft(FaultID.telemetryGarbled, stage: "harbor.missingOk")
        }
        
        if !ok {
            throw CockpitFault.denial(FaultID.dashRefusedFlag, stage: "harbor.okFalse")
        }
        
        guard let url = json["url"] as? String, !url.isEmpty else {
            throw CockpitFault.soft(FaultID.telemetryGarbled, stage: "harbor.missingURL")
        }
        
        return url
    }
}

extension ThrottleInfo: Error {}
