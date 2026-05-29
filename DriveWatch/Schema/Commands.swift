import Foundation

enum CockpitCommand {
    case warmUp
    case acceptOdometer([String: String])
    case acceptRoutes([String: String])
    case beginPulse
    case greenlightConsent
    case skipConsent
    case fireDeadline
}

enum ReducerAction {
    case loadFromArchive(Telemetry)
    case applyOdometer([String: String])
    case applyRoutes([String: String])
    case flagOrganicCruised
    case anchorDashboard(url: String, mode: String)
    case sealConsent(buckled: Bool, ejected: Bool, at: Date)
    case freshenConsentDate(Date)
}

enum CockpitEffect {
    case persistArchive
    case stampDashStorage(url: String, mode: String)
    case markPrimed
    case fetchOrganicRefetch
    case fetchHarbor
    case requestConsentDialog
    case armPushReceiver
    case emitOutcome(DriveOutcome)
    case clearPushURL
}
