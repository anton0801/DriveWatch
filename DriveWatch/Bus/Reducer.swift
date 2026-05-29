import Foundation

enum TelemetryReducer {
    
    static func reduce(_ telemetry: Telemetry, _ action: ReducerAction) -> Telemetry {
        var next = telemetry
        
        switch action {
        case .loadFromArchive(let snap):
            next = snap
            
        case .applyOdometer(let dict):
            next.odometer = dict
            
        case .applyRoutes(let dict):
            next.routes = dict
            
        case .flagOrganicCruised:
            next.organicCruised = true
            
        case .anchorDashboard(let url, let mode):
            next.dashURL = url
            next.dashMode = mode
            next.unstarted = false
            next.parked = true
            
        case .sealConsent(let buckled, let ejected, let at):
            next.consentBuckled = buckled
            next.consentEjected = ejected
            next.consentStampedAt = at
            
        case .freshenConsentDate(let date):
            next.consentStampedAt = date
        }
        
        return next
    }
}
