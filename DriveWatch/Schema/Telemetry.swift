import Foundation

struct CockpitArchive: Codable {
    let odometer: [String: String]
    let routes: [String: String]
    let dashURL: String?
    let dashMode: String?
    let unstarted: Bool
    let consentBuckled: Bool
    let consentEjected: Bool
    let consentStampedAt: Date?
}

struct Telemetry {
    var odometer: [String: String] = [:]
    var routes: [String: String] = [:]
    var dashURL: String? = nil
    var dashMode: String? = nil
    var unstarted: Bool = true
    var parked: Bool = false
    var organicCruised: Bool = false
    var consentBuckled: Bool = false
    var consentEjected: Bool = false
    var consentStampedAt: Date? = nil
    
    var odometerReady: Bool { !odometer.isEmpty }
    var organicRide: Bool { odometer["af_status"] == "Organic" }
    
    var consentRipe: Bool {
        guard !consentBuckled && !consentEjected else { return false }
        if let date = consentStampedAt {
            let elapsed = Date().timeIntervalSince(date) / 86400
            return elapsed >= 3
        }
        return true
    }
    
    static func hydrate(from archive: CockpitArchive) -> Telemetry {
        var t = Telemetry()
        t.odometer = archive.odometer
        t.routes = archive.routes
        t.dashURL = archive.dashURL
        t.dashMode = archive.dashMode
        t.unstarted = archive.unstarted
        t.consentBuckled = archive.consentBuckled
        t.consentEjected = archive.consentEjected
        t.consentStampedAt = archive.consentStampedAt
        return t
    }
    
    func crystallize() -> CockpitArchive {
        CockpitArchive(
            odometer: odometer, routes: routes,
            dashURL: dashURL, dashMode: dashMode,
            unstarted: unstarted,
            consentBuckled: consentBuckled, consentEjected: consentEjected,
            consentStampedAt: consentStampedAt
        )
    }
}

enum DriveOutcome: Equatable {
    case idling
    case requestConsent
    case openDashboard
    case parkedInGarage
}
