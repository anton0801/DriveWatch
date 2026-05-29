import SwiftUI
import UserNotifications
import Combine

// MARK: - App State (EnvironmentObject)
class AppState: ObservableObject {
    @AppStorage("appTheme") var themeRaw: String = AppTheme.dark.rawValue
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("selectedTab") var selectedTab: Int = 0
    @AppStorage("distanceUnit") var distanceUnit: String = "km"
    @AppStorage("currency") var currency: String = "EUR"
    @AppStorage("language") var language: String = "English"

    var theme: AppTheme {
        get { AppTheme(rawValue: themeRaw) ?? .dark }
        set { themeRaw = newValue.rawValue }
    }
}

// MARK: - Routes ViewModel
class RoutesViewModel: ObservableObject {
    @Published var routes: [Route] = []
    @Published var searchText: String = ""
    @Published var selectedCategory: Route.RouteCategory? = nil

    private let storageKey = "dw_routes"

    init() { load() }

    var filtered: [Route] {
        routes.filter { route in
            let matchesSearch = searchText.isEmpty || route.name.localizedCaseInsensitiveContains(searchText)
                || route.startPoint.localizedCaseInsensitiveContains(searchText)
                || route.endPoint.localizedCaseInsensitiveContains(searchText)
            let matchesCategory = selectedCategory == nil || route.category == selectedCategory
            return matchesSearch && matchesCategory
        }
    }

    func add(_ route: Route) {
        routes.insert(route, at: 0)
        save()
    }

    func update(_ route: Route) {
        if let idx = routes.firstIndex(where: { $0.id == route.id }) {
            routes[idx] = route
            save()
        }
    }

    func delete(at offsets: IndexSet) {
        routes.remove(atOffsets: offsets)
        save()
    }

    func delete(_ route: Route) {
        routes.removeAll { $0.id == route.id }
        save()
    }

    func toggleFavorite(_ route: Route) {
        if let idx = routes.firstIndex(where: { $0.id == route.id }) {
            routes[idx].isFavorite.toggle()
            save()
        }
    }

    func markUsed(_ route: Route) {
        if let idx = routes.firstIndex(where: { $0.id == route.id }) {
            routes[idx].lastUsed = Date()
            save()
        }
    }

    private func save() { PersistenceHelper.save(routes, key: storageKey) }
    private func load() {
        routes = PersistenceHelper.load([Route].self, key: storageKey) ?? Self.sampleRoutes()
    }

    static func sampleRoutes() -> [Route] {
        [
            Route(name: "Home → Office", startPoint: "Calle Mayor 12", endPoint: "Av. del Puerto 45",
                  distanceKm: 12.4, avgDurationMinutes: 22, category: .work,
                  notes: "Fastest via N-332", isFavorite: true),
            Route(name: "Office → Supermarket", startPoint: "Av. del Puerto 45", endPoint: "Mercadona Torrevieja",
                  distanceKm: 3.8, avgDurationMinutes: 9, category: .shopping, notes: ""),
            Route(name: "Home → Beach", startPoint: "Calle Mayor 12", endPoint: "Playa del Cura",
                  distanceKm: 2.1, avgDurationMinutes: 7, category: .other, notes: "Parking on Calle Apolo"),
            Route(name: "Torrevieja → Alicante", startPoint: "Torrevieja Centro", endPoint: "Alicante Centro",
                  distanceKm: 49.2, avgDurationMinutes: 45, category: .work, notes: "Via A-70 avoid peak hours")
        ]
    }
}

// MARK: - Trips ViewModel
class TripsViewModel: ObservableObject {
    @Published var trips: [Trip] = []
    @Published var filterDate: Date? = nil
    @Published var filterTraffic: Trip.TrafficLevel? = nil

    private let storageKey = "dw_trips"

    init() { load() }

    var filtered: [Trip] {
        trips.filter { trip in
            let matchesDate: Bool
            if let fd = filterDate {
                matchesDate = Calendar.current.isDate(trip.date, inSameDayAs: fd)
            } else { matchesDate = true }
            let matchesTraffic = filterTraffic == nil || trip.trafficLevel == filterTraffic
            return matchesDate && matchesTraffic
        }.sorted { $0.date > $1.date }
    }

    var todayTrips: [Trip] {
        trips.filter { Calendar.current.isDateInToday($0.date) }
    }

    var thisWeekTrips: [Trip] {
        let start = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return trips.filter { $0.date >= start }
    }

    var totalDistanceThisWeek: Double {
        thisWeekTrips.reduce(0) { $0 + $1.distanceKm }
    }

    var totalFuelThisWeek: Double {
        thisWeekTrips.reduce(0) { $0 + $1.fuelCostEur }
    }

    var avgDurationThisWeek: Double {
        guard !thisWeekTrips.isEmpty else { return 0 }
        return Double(thisWeekTrips.reduce(0) { $0 + $1.durationMinutes }) / Double(thisWeekTrips.count)
    }

    func weeklyTripCounts() -> [String: Int] {
        let cal = Calendar.current
        var counts: [String: Int] = ["Mon":0,"Tue":0,"Wed":0,"Thu":0,"Fri":0,"Sat":0,"Sun":0]
        let days = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
        for trip in thisWeekTrips {
            let weekday = cal.component(.weekday, from: trip.date)
            let label = days[weekday - 1]
            counts[label, default: 0] += 1
        }
        return counts
    }

    func add(_ trip: Trip) {
        trips.insert(trip, at: 0)
        save()
    }

    func update(_ trip: Trip) {
        if let idx = trips.firstIndex(where: { $0.id == trip.id }) {
            trips[idx] = trip; save()
        }
    }

    func delete(_ trip: Trip) {
        trips.removeAll { $0.id == trip.id }; save()
    }

    func tripsFor(routeId: UUID) -> [Trip] {
        trips.filter { $0.routeId == routeId }
    }

    private func save() { PersistenceHelper.save(trips, key: storageKey) }
    private func load() {
        trips = PersistenceHelper.load([Trip].self, key: storageKey) ?? Self.sampleTrips()
    }

    static func sampleTrips() -> [Trip] {
        let now = Date()
        let cal = Calendar.current
        return [
            Trip(routeName: "Home → Office", date: now,
                 durationMinutes: 24, distanceKm: 12.4, fuelCostEur: 1.86,
                 trafficLevel: .moderate, notes: "Slight delay near roundabout",
                 startTime: cal.date(bySettingHour: 8, minute: 10, second: 0, of: now)!,
                 endTime: cal.date(bySettingHour: 8, minute: 34, second: 0, of: now)!),
            Trip(routeName: "Home → Office",
                 date: cal.date(byAdding: .day, value: -1, to: now)!,
                 durationMinutes: 19, distanceKm: 12.4, fuelCostEur: 1.86,
                 trafficLevel: .free, notes: "",
                 startTime: cal.date(bySettingHour: 8, minute: 5, second: 0, of: cal.date(byAdding: .day, value: -1, to: now)!)!,
                 endTime: cal.date(bySettingHour: 8, minute: 24, second: 0, of: cal.date(byAdding: .day, value: -1, to: now)!)!),
            Trip(routeName: "Torrevieja → Alicante",
                 date: cal.date(byAdding: .day, value: -2, to: now)!,
                 durationMinutes: 52, distanceKm: 49.2, fuelCostEur: 7.38,
                 trafficLevel: .heavy, notes: "Traffic jam on A-70",
                 startTime: cal.date(bySettingHour: 9, minute: 0, second: 0, of: cal.date(byAdding: .day, value: -2, to: now)!)!,
                 endTime: cal.date(bySettingHour: 9, minute: 52, second: 0, of: cal.date(byAdding: .day, value: -2, to: now)!)!),
            Trip(routeName: "Home → Beach",
                 date: cal.date(byAdding: .day, value: -3, to: now)!,
                 durationMinutes: 8, distanceKm: 2.1, fuelCostEur: 0.32,
                 trafficLevel: .free, notes: "",
                 startTime: cal.date(bySettingHour: 10, minute: 30, second: 0, of: cal.date(byAdding: .day, value: -3, to: now)!)!,
                 endTime: cal.date(bySettingHour: 10, minute: 38, second: 0, of: cal.date(byAdding: .day, value: -3, to: now)!)!)
        ]
    }
}

// MARK: - Alerts ViewModel
class AlertsViewModel: ObservableObject {
    @Published var alerts: [TrafficAlert] = []

    private let storageKey = "dw_alerts"

    init() { load() }

    var unreadCount: Int { alerts.filter { !$0.isRead }.count }

    func markRead(_ alert: TrafficAlert) {
        if let idx = alerts.firstIndex(where: { $0.id == alert.id }) {
            alerts[idx].isRead = true; save()
        }
    }

    func markAllRead() {
        for idx in alerts.indices { alerts[idx].isRead = true }
        save()
    }

    func add(_ alert: TrafficAlert) {
        alerts.insert(alert, at: 0); save()
    }

    func delete(_ alert: TrafficAlert) {
        alerts.removeAll { $0.id == alert.id }; save()
    }

    private func save() { PersistenceHelper.save(alerts, key: storageKey) }
    private func load() {
        alerts = PersistenceHelper.load([TrafficAlert].self, key: storageKey) ?? Self.sampleAlerts()
    }

    static func sampleAlerts() -> [TrafficAlert] {
        [
            TrafficAlert(title: "Heavy Traffic on N-332", message: "Expect 15-min delay near Torrevieja exit.",
                         severity: .warning, routeName: "Home → Office", estimatedDelay: 15),
            TrafficAlert(title: "Road Works A-70", message: "Lane closure between km 14 and km 17.",
                         severity: .critical, routeName: "Torrevieja → Alicante", estimatedDelay: 25),
            TrafficAlert(title: "Accident Cleared", message: "Traffic flowing normally on Av. del Puerto.",
                         severity: .info, routeName: "Office → Supermarket", isRead: true, estimatedDelay: 0)
        ]
    }
}

// MARK: - Expenses ViewModel
class ExpensesViewModel: ObservableObject {
    @Published var expenses: [ExpenseNote] = []

    private let storageKey = "dw_expenses"

    init() { load() }

    var totalThisMonth: Double {
        let start = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date())) ?? Date()
        return expenses.filter { $0.date >= start }.reduce(0) { $0 + $1.amount }
    }

    var byCategory: [ExpenseNote.ExpenseCategory: Double] {
        var dict: [ExpenseNote.ExpenseCategory: Double] = [:]
        for e in expenses { dict[e.category, default: 0] += e.amount }
        return dict
    }

    func add(_ expense: ExpenseNote) {
        expenses.insert(expense, at: 0); save()
    }

    func delete(_ expense: ExpenseNote) {
        expenses.removeAll { $0.id == expense.id }; save()
    }

    private func save() { PersistenceHelper.save(expenses, key: storageKey) }
    private func load() {
        expenses = PersistenceHelper.load([ExpenseNote].self, key: storageKey) ?? Self.sampleExpenses()
    }

    static func sampleExpenses() -> [ExpenseNote] {
        let now = Date()
        return [
            ExpenseNote(title: "Morning Fuel", amount: 45.00, category: .fuel, notes: "Full tank"),
            ExpenseNote(title: "Parking Alicante", amount: 3.50, category: .parking, date: Calendar.current.date(byAdding: .day, value: -1, to: now)!, notes: "2 hours"),
            ExpenseNote(title: "AP-7 Toll", amount: 6.80, category: .toll, date: Calendar.current.date(byAdding: .day, value: -2, to: now)!, notes: "Return trip"),
            ExpenseNote(title: "Oil Change", amount: 68.00, category: .maintenance, date: Calendar.current.date(byAdding: .day, value: -10, to: now)!, notes: "At AutoCentro")
        ]
    }
}

@MainActor
final class DashViewModel: ObservableObject {
    
    @Published var navigateToMain = false {
        didSet {
            if navigateToMain {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var navigateToWeb = false {
        didSet {
            if navigateToWeb {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var showPermissionPrompt = false
    @Published var showOfflineView = false
    
    private let tree: DependencyTree
    private var cancellables = Set<AnyCancellable>()
    private var deadlineTask: Task<Void, Never>?
    
    private var uiLocked: Bool = false
    
    init() {
        self.tree = DependencyTree()
        wireUp()
    }
    
    deinit {
        deadlineTask?.cancel()
    }
    
    private func wireUp() {
        tree.effectDispatcher.outcomePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] outcome in
                self?.handleOutcome(outcome)
            }
            .store(in: &cancellables)
    }
    
    func boot() {
        Task {
            await tree.commandBus.issue(.warmUp)
            armDeadline()
        }
    }
    
    func ingestAttribution(_ data: [String: Any]) {
        Task {
            let mapped = data.mapValues { "\($0)" }
            await tree.commandBus.issue(.acceptOdometer(mapped))
            await tree.commandBus.issue(.beginPulse)
        }
    }
    
    func ingestDeeplinks(_ data: [String: Any]) {
        Task {
            let mapped = data.mapValues { "\($0)" }
            await tree.commandBus.issue(.acceptRoutes(mapped))
        }
    }
    
    func acceptConsent() {
        Task {
            await tree.commandBus.issue(.greenlightConsent)
            self.showPermissionPrompt = false
        }
    }
    
    func skipConsent() {
        showPermissionPrompt = false
        Task {
            await tree.commandBus.issue(.skipConsent)
        }
    }
    
    func networkConnectivityChanged(_ connected: Bool) {
        showOfflineView = !connected
    }
    
    private func handleOutcome(_ outcome: DriveOutcome) {
        guard !uiLocked else {
            return
        }
        
        switch outcome {
        case .idling:
            break
        case .requestConsent:
            showPermissionPrompt = true
        case .openDashboard:
            navigateToWeb = true
        case .parkedInGarage:
            navigateToMain = true
        }
    }
    
    private func armDeadline() {
        deadlineTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            
            guard let self = self else { return }
            
            let shouldFire = self.tree.effectDispatcher.reportDeadlineFire()
            if shouldFire {
                self.handleOutcome(.parkedInGarage)
            }
        }
    }
}

// MARK: - Notifications ViewModel
class NotificationsViewModel: ObservableObject {
    @Published var setting: NotificationSetting {
        didSet { saveSetting() }
    }

    init() {
        setting = PersistenceHelper.load(NotificationSetting.self, key: "dw_notifications") ?? NotificationSetting()
    }

    func saveSetting() {
        PersistenceHelper.save(setting, key: "dw_notifications")
    }

    func requestPermissionAndSchedule() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                if granted { self.scheduleNotifications() }
            }
        }
    }

    func scheduleNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        guard setting.isEnabled else { return }

        for type in setting.types {
            let content = UNMutableNotificationContent()
            content.title = "Drive Watch"
            content.body = notificationBody(for: type)
            content.sound = .default

            let cal = Calendar.current
            var components = cal.dateComponents([.hour, .minute], from: setting.time)

            switch setting.frequency {
            case .daily:
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                let request = UNNotificationRequest(identifier: "dw_\(type.rawValue)", content: content, trigger: trigger)
                UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
            case .workdays:
                for weekday in 2...6 {
                    components.weekday = weekday
                    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                    let request = UNNotificationRequest(identifier: "dw_\(type.rawValue)_\(weekday)", content: content, trigger: trigger)
                    UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
                }
            case .weekly:
                components.weekday = 2 // Monday
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                let request = UNNotificationRequest(identifier: "dw_\(type.rawValue)_weekly", content: content, trigger: trigger)
                UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
            }
        }
    }

    private func notificationBody(for type: NotificationSetting.NotificationType) -> String {
        switch type {
        case .trafficAlert: return "Check traffic on your saved routes before you leave."
        case .tripReminder: return "Don't forget to log today's trips in Drive Watch."
        case .weeklyReport: return "Your weekly driving report is ready. Tap to view."
        case .expenseReminder: return "Add any driving expenses from this week."
        }
    }
}
