import Foundation

@MainActor
final class DependencyTree {
    
    let depot: ArchiveDepot
    let beacon: BeaconRelay
    let harbor: HarborQuery
    let gateway: ConsentGateway
    
    let effectDispatcher: EffectDispatcher
    let commandBus: CommandBus
    
    init() {
        self.depot = ArchivedDepot()
        self.beacon = AppsFlyerBeaconRelay()
        self.harbor = HTTPHarborQuery()
        self.gateway = NotificationConsentGateway()
        
        self.effectDispatcher = EffectDispatcher(
            depot: depot, beacon: beacon, harbor: harbor, gateway: gateway
        )
        
        self.commandBus = CommandBus(
            initialTelemetry: Telemetry(),
            effectDispatcher: effectDispatcher
        )
        
        effectDispatcher.bus = commandBus
        
        commandBus.registerHandler(WarmUpHandler(depot: depot))
        commandBus.registerHandler(OdometerIntakeHandler())
        commandBus.registerHandler(RoutesIntakeHandler())
        commandBus.registerHandler(PulseHandler())
        commandBus.registerHandler(ConsentApprovalHandler())
        commandBus.registerHandler(ConsentSkipHandler())
        commandBus.registerHandler(DeadlineHandler())
    }
}
