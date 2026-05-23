import SwiftUI
import Foundation

// MARK: - Route Model
struct Route: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var startPoint: String
    var endPoint: String
    var distanceKm: Double
    var avgDurationMinutes: Int
    var category: RouteCategory
    var notes: String
    var isFavorite: Bool = false
    var createdAt: Date = Date()
    var lastUsed: Date?

    enum RouteCategory: String, Codable, CaseIterable {
        case work = "Work"
        case home = "Home"
        case shopping = "Shopping"
        case other = "Other"

        var icon: String {
            switch self {
            case .work: return "building.2.fill"
            case .home: return "house.fill"
            case .shopping: return "cart.fill"
            case .other: return "mappin.fill"
            }
        }
        var color: Color {
            switch self {
            case .work: return .accentCyan
            case .home: return .accentGreen
            case .shopping: return .accentYellow
            case .other: return .accentOrange
            }
        }
    }
}

// MARK: - Trip Model
struct Trip: Identifiable, Codable {
    var id = UUID()
    var routeId: UUID?
    var routeName: String
    var date: Date
    var durationMinutes: Int
    var distanceKm: Double
    var fuelCostEur: Double
    var trafficLevel: TrafficLevel
    var notes: String
    var startTime: Date
    var endTime: Date

    enum TrafficLevel: String, Codable, CaseIterable {
        case free = "Free"
        case moderate = "Moderate"
        case heavy = "Heavy"
        case blocked = "Blocked"

        var color: Color {
            switch self {
            case .free: return .accentGreen
            case .moderate: return .accentYellow
            case .heavy: return .accentOrange
            case .blocked: return .accentRed
            }
        }
        var icon: String {
            switch self {
            case .free: return "checkmark.circle.fill"
            case .moderate: return "exclamationmark.circle.fill"
            case .heavy: return "xmark.circle.fill"
            case .blocked: return "stop.circle.fill"
            }
        }
    }
}

// MARK: - Traffic Alert Model
struct TrafficAlert: Identifiable, Codable {
    var id = UUID()
    var title: String
    var message: String
    var severity: AlertSeverity
    var routeName: String
    var createdAt: Date = Date()
    var isRead: Bool = false
    var estimatedDelay: Int // minutes

    enum AlertSeverity: String, Codable, CaseIterable {
        case info = "Info"
        case warning = "Warning"
        case critical = "Critical"

        var color: Color {
            switch self {
            case .info: return .accentCyan
            case .warning: return .accentYellow
            case .critical: return .accentRed
            }
        }
        var icon: String {
            switch self {
            case .info: return "info.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .critical: return "xmark.octagon.fill"
            }
        }
    }
}

// MARK: - Expense Note Model
struct ExpenseNote: Identifiable, Codable {
    var id = UUID()
    var tripId: UUID?
    var title: String
    var amount: Double
    var category: ExpenseCategory
    var date: Date = Date()
    var notes: String

    enum ExpenseCategory: String, Codable, CaseIterable {
        case fuel = "Fuel"
        case parking = "Parking"
        case toll = "Toll"
        case maintenance = "Maintenance"
        case other = "Other"

        var icon: String {
            switch self {
            case .fuel: return "fuelpump.fill"
            case .parking: return "p.circle.fill"
            case .toll: return "arrow.up.right.circle.fill"
            case .maintenance: return "wrench.fill"
            case .other: return "ellipsis.circle.fill"
            }
        }
        var color: Color {
            switch self {
            case .fuel: return .accentOrange
            case .parking: return .accentCyan
            case .toll: return .accentYellow
            case .maintenance: return .accentRed
            case .other: return .textSecondary
            }
        }
    }
}

// MARK: - Notification Setting
struct NotificationSetting: Codable {
    var isEnabled: Bool = true
    var time: Date = Calendar.current.date(bySettingHour: 7, minute: 30, second: 0, of: Date()) ?? Date()
    var frequency: NotificationFrequency = .daily
    var types: [NotificationType] = NotificationType.allCases

    enum NotificationFrequency: String, Codable, CaseIterable {
        case daily = "Daily"
        case workdays = "Workdays"
        case weekly = "Weekly"
    }

    enum NotificationType: String, Codable, CaseIterable {
        case trafficAlert = "Traffic Alerts"
        case tripReminder = "Trip Reminders"
        case weeklyReport = "Weekly Reports"
        case expenseReminder = "Expense Reminders"

        var icon: String {
            switch self {
            case .trafficAlert: return "exclamationmark.triangle.fill"
            case .tripReminder: return "car.fill"
            case .weeklyReport: return "chart.bar.fill"
            case .expenseReminder: return "eurosign.circle.fill"
            }
        }
    }
}

// MARK: - Route Comparison
struct RouteComparison: Identifiable {
    var id = UUID()
    var routeA: Route
    var routeB: Route
    var tripsA: [Trip]
    var tripsB: [Trip]

    var avgDurationA: Double {
        guard !tripsA.isEmpty else { return Double(routeA.avgDurationMinutes) }
        return Double(tripsA.reduce(0) { $0 + $1.durationMinutes }) / Double(tripsA.count)
    }
    var avgDurationB: Double {
        guard !tripsB.isEmpty else { return Double(routeB.avgDurationMinutes) }
        return Double(tripsB.reduce(0) { $0 + $1.durationMinutes }) / Double(tripsB.count)
    }
    var avgFuelA: Double {
        guard !tripsA.isEmpty else { return routeA.distanceKm * 0.08 }
        return tripsA.reduce(0) { $0 + $1.fuelCostEur } / Double(tripsA.count)
    }
    var avgFuelB: Double {
        guard !tripsB.isEmpty else { return routeB.distanceKm * 0.08 }
        return tripsB.reduce(0) { $0 + $1.fuelCostEur } / Double(tripsB.count)
    }
    var bestRoute: Route { avgDurationA <= avgDurationB ? routeA : routeB }
}

// MARK: - App Theme
enum AppTheme: String, CaseIterable {
    case dark = "Dark"
    case light = "Light"
    case system = "System"

    var colorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}

// MARK: - Persistence Helper
struct PersistenceHelper {
    static func save<T: Codable>(_ object: T, key: String) {
        if let data = try? JSONEncoder().encode(object) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func load<T: Codable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
