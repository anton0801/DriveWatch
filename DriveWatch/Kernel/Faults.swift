import Foundation

struct CockpitFault: LocalizedError {
    
    enum Category: String {
        case soft
        case network
        case denial
    }
    
    let category: Category
    let identifier: String
    let stage: String
    let timestamp: Date
    
    init(category: Category, identifier: String, stage: String) {
        self.category = category
        self.identifier = identifier
        self.stage = stage
        self.timestamp = Date()
    }
    
    var errorDescription: String? {
        "CockpitFault[\(category.rawValue)] \(identifier) @ \(stage)"
    }
    
    var failureReason: String? {
        switch category {
        case .soft: return "Soft fault — data issue"
        case .network: return "Network fault — wire issue"
        case .denial: return "Denial fault — server refused"
        }
    }
    
    var isDenial: Bool { category == .denial }
    var isNetwork: Bool { category == .network }
    var isSoft: Bool { category == .soft }
}

enum FaultID {
    // Soft
    static let cockpitSilent = "COCKPIT_SILENT"
    static let telemetryGarbled = "TELEMETRY_GARBLED"
    
    // Network
    static let engineStalled = "ENGINE_STALLED"
    static let fuelCongested = "FUEL_CONGESTED"
    static let dashColdTimeout = "DASH_COLD_TIMEOUT"
    
    // Denial
    static let dashBlocked404 = "DASH_BLOCKED_404"
    static let dashRefusedFlag = "DASH_REFUSED_FLAG"
}

extension CockpitFault {
    static func soft(_ id: String, stage: String) -> CockpitFault {
        CockpitFault(category: .soft, identifier: id, stage: stage)
    }
    
    static func network(_ id: String, stage: String) -> CockpitFault {
        CockpitFault(category: .network, identifier: id, stage: stage)
    }
    
    static func denial(_ id: String, stage: String) -> CockpitFault {
        CockpitFault(category: .denial, identifier: id, stage: stage)
    }
}

struct ThrottleInfo {
    let retryAfterSeconds: TimeInterval
}
