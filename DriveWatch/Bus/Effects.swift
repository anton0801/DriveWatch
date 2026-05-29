import Foundation
import Combine
import AppsFlyerLib

@MainActor
final class EffectDispatcher {
        
    private let depot: ArchiveDepot
    private let beacon: BeaconRelay
    private let harbor: HarborQuery
    private let gateway: ConsentGateway
        
    private let outcomeSubject = PassthroughSubject<DriveOutcome, Never>()
    var outcomePublisher: AnyPublisher<DriveOutcome, Never> {
        outcomeSubject.eraseToAnyPublisher()
    }
    
    private(set) var sequenceCompleted: Bool = false
    var isSequenceCompleted: Bool { sequenceCompleted }
    
    weak var bus: CommandBus?
    
    init(depot: ArchiveDepot, beacon: BeaconRelay, harbor: HarborQuery, gateway: ConsentGateway) {
        self.depot = depot
        self.beacon = beacon
        self.harbor = harbor
        self.gateway = gateway
    }
    
    func dispatch(_ effect: CockpitEffect, snapshot: Telemetry) async {
        switch effect {
        case .persistArchive:
            depot.stash(snapshot.crystallize())
            
        case .stampDashStorage(let url, let mode):
            depot.recordDashStorage(url: url, mode: mode)
            
        case .markPrimed:
            depot.markPrimedFlag()
            
        case .clearPushURL:
            UserDefaults.standard.removeObject(forKey: CockpitDictKey.pushURL)
            
        case .fetchOrganicRefetch:
            await performOrganicRefetch(snapshot: snapshot)
            
        case .fetchHarbor:
            await performHarborFetch(snapshot: snapshot)
            
        case .requestConsentDialog:
            await performConsentDialog(snapshot: snapshot)
            
        case .armPushReceiver:
            gateway.enablePushReceiver()
            
        case .emitOutcome(let outcome):
            emitOutcome(outcome)
        }
    }
    
    private func performOrganicRefetch(snapshot: Telemetry) async {
        try? await Task.sleep(nanoseconds: 5_000_000_000)
        
        guard let bus = bus, !bus.currentTelemetry().parked else {
            await bus?.issue(.beginPulse)
            return
        }
        
        let deviceID = AppsFlyerLib.shared().getAppsFlyerUID()
        
        do {
            var fetched = try await beacon.ping(deviceID: deviceID)
            
            let routes = bus.currentTelemetry().routes
            for (k, v) in routes {
                if fetched[k] == nil { fetched[k] = v }
            }
            
            let mapped = fetched.mapValues { "\($0)" }
            
            await bus.issue(.acceptOdometer(mapped))
        } catch {
        }
        
        // Теперь идём к harbor
        await performHarborFetch(snapshot: bus.currentTelemetry())
    }
    
    private func performHarborFetch(snapshot: Telemetry) async {
        guard snapshot.odometerReady else {
            emitOutcome(.idling)
            return
        }
        
        let seed = snapshot.odometer.mapValues { $0 as Any }
        
        do {
            let url = try await harbor.solicit(seed: seed)
            
            let needsConsent = snapshot.consentRipe
            
            await bus?.issue(.acceptOdometer(snapshot.odometer))
            
            depot.stash({
                var s = snapshot
                s.dashURL = url
                s.dashMode = "Active"
                s.unstarted = false
                s.parked = true
                return s.crystallize()
            }())
            depot.recordDashStorage(url: url, mode: "Active")
            depot.markPrimedFlag()
            UserDefaults.standard.removeObject(forKey: CockpitDictKey.pushURL)
            
            if let bus = bus {
                bus.telemetry = TelemetryReducer.reduce(
                    bus.telemetry,
                    .anchorDashboard(url: url, mode: "Active")
                )
            }
            
            emitOutcome(needsConsent ? .requestConsent : .openDashboard)
        } catch {
            emitOutcome(.parkedInGarage)
        }
    }
    
    private func performConsentDialog(snapshot: Telemetry) async {
        let granted = await gateway.solicitConsent()
        let now = Date()
        
        if let bus = bus {
            bus.telemetry = TelemetryReducer.reduce(
                bus.telemetry,
                .sealConsent(buckled: granted, ejected: !granted, at: now)
            )
        }
        
        depot.stash(bus?.currentTelemetry().crystallize() ?? snapshot.crystallize())
        
        if granted {
            gateway.enablePushReceiver()
        }
        
        emitOutcome(.openDashboard)
    }
    
    private func emitOutcome(_ outcome: DriveOutcome) {
        if case .idling = outcome {
            return
        }
        
        sequenceCompleted = true
        outcomeSubject.send(outcome)
    }
    
    func reportDeadlineFire() -> Bool {
        guard !sequenceCompleted else {
            return false
        }
        sequenceCompleted = true
        return true
    }
}
