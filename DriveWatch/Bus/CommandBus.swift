import Foundation

protocol CommandHandler: AnyObject {
    func canManage(_ command: CockpitCommand) -> Bool
    
    func transmute(_ command: CockpitCommand, snapshot: Telemetry) async -> (actions: [ReducerAction], effects: [CockpitEffect])
}

@MainActor
final class CommandBus {
    
    private var handlers: [CommandHandler] = []
    var telemetry: Telemetry
    
    private let effectDispatcher: EffectDispatcher
    
    init(initialTelemetry: Telemetry, effectDispatcher: EffectDispatcher) {
        self.telemetry = initialTelemetry
        self.effectDispatcher = effectDispatcher
    }
    
    func registerHandler(_ handler: CommandHandler) {
        handlers.append(handler)
    }
    
    func issue(_ command: CockpitCommand) async {
        if effectDispatcher.isSequenceCompleted, !command.isConsentAction {
            return
        }
        
        guard let handler = handlers.first(where: { $0.canManage(command) }) else {
            return
        }
        
        let (actions, effects) = await handler.transmute(command, snapshot: telemetry)
        
        for action in actions {
            telemetry = TelemetryReducer.reduce(telemetry, action)
        }
        
        for effect in effects {
            if effectDispatcher.isSequenceCompleted, !command.isConsentAction {
                return
            }
            await effectDispatcher.dispatch(effect, snapshot: telemetry)
        }
    }
    
    func currentTelemetry() -> Telemetry { telemetry }
    
    private func label(_ command: CockpitCommand) -> String {
        switch command {
        case .warmUp: return "warmUp"
        case .acceptOdometer: return "acceptOdometer"
        case .acceptRoutes: return "acceptRoutes"
        case .beginPulse: return "beginPulse"
        case .greenlightConsent: return "greenlightConsent"
        case .skipConsent: return "skipConsent"
        case .fireDeadline: return "fireDeadline"
        }
    }
}

extension CockpitCommand {
    var isConsentAction: Bool {
        switch self {
        case .greenlightConsent, .skipConsent: return true
        default: return false
        }
    }
}

final class WarmUpHandler: CommandHandler {
    private let depot: ArchiveDepot
    
    init(depot: ArchiveDepot) {
        self.depot = depot
    }
    
    func canManage(_ command: CockpitCommand) -> Bool {
        if case .warmUp = command { return true }
        return false
    }
    
    func transmute(_ command: CockpitCommand, snapshot: Telemetry) async -> (actions: [ReducerAction], effects: [CockpitEffect]) {
        let archive = depot.revive()
        let restored = Telemetry.hydrate(from: archive)
        return ([.loadFromArchive(restored)], [])
    }
}

final class OdometerIntakeHandler: CommandHandler {
    func canManage(_ command: CockpitCommand) -> Bool {
        if case .acceptOdometer = command { return true }
        return false
    }
    
    func transmute(_ command: CockpitCommand, snapshot: Telemetry) async -> (actions: [ReducerAction], effects: [CockpitEffect]) {
        if case .acceptOdometer(let dict) = command {
            return ([.applyOdometer(dict)], [.persistArchive])
        }
        return ([], [])
    }
}

final class RoutesIntakeHandler: CommandHandler {
    func canManage(_ command: CockpitCommand) -> Bool {
        if case .acceptRoutes = command { return true }
        return false
    }
    
    func transmute(_ command: CockpitCommand, snapshot: Telemetry) async -> (actions: [ReducerAction], effects: [CockpitEffect]) {
        if case .acceptRoutes(let dict) = command {
            return ([.applyRoutes(dict)], [.persistArchive])
        }
        return ([], [])
    }
}

final class PulseHandler: CommandHandler {
    func canManage(_ command: CockpitCommand) -> Bool {
        if case .beginPulse = command { return true }
        return false
    }
    
    func transmute(_ command: CockpitCommand, snapshot: Telemetry) async -> (actions: [ReducerAction], effects: [CockpitEffect]) {
        if let pushURL = UserDefaults.standard.string(forKey: CockpitDictKey.pushURL),
           !pushURL.isEmpty {
            
            let needsConsent = snapshot.consentRipe
            
            return (
                [.anchorDashboard(url: pushURL, mode: "Active")],
                [
                    .persistArchive,
                    .stampDashStorage(url: pushURL, mode: "Active"),
                    .markPrimed,
                    .clearPushURL,
                    .emitOutcome(needsConsent ? .requestConsent : .openDashboard)
                ]
            )
        }
        
        guard snapshot.odometerReady else {
            return ([], [.emitOutcome(.idling)])
        }
        
        if snapshot.organicRide && snapshot.unstarted && !snapshot.organicCruised {
            return (
                [.flagOrganicCruised],
                [.persistArchive, .fetchOrganicRefetch]
            )
        }
        
        return ([], [.fetchHarbor])
    }
}

final class ConsentApprovalHandler: CommandHandler {
    func canManage(_ command: CockpitCommand) -> Bool {
        if case .greenlightConsent = command { return true }
        return false
    }
    
    func transmute(_ command: CockpitCommand, snapshot: Telemetry) async -> (actions: [ReducerAction], effects: [CockpitEffect]) {
        let _ = snapshot.consentBuckled
        let _ = snapshot.consentEjected
        
        return ([], [.requestConsentDialog])
    }
}

final class ConsentSkipHandler: CommandHandler {
    func canManage(_ command: CockpitCommand) -> Bool {
        if case .skipConsent = command { return true }
        return false
    }
    
    func transmute(_ command: CockpitCommand, snapshot: Telemetry) async -> (actions: [ReducerAction], effects: [CockpitEffect]) {
        let now = Date()
        return (
            [.freshenConsentDate(now)],
            [.persistArchive, .emitOutcome(.openDashboard)]
        )
    }
}

final class DeadlineHandler: CommandHandler {
    func canManage(_ command: CockpitCommand) -> Bool {
        if case .fireDeadline = command { return true }
        return false
    }
    
    func transmute(_ command: CockpitCommand, snapshot: Telemetry) async -> (actions: [ReducerAction], effects: [CockpitEffect]) {
        return ([], [.emitOutcome(.parkedInGarage)])
    }
}
