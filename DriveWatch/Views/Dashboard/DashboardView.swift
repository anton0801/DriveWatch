import SwiftUI

#Preview {
    DashboardView()
        .environmentObject(TripsViewModel())
        .environmentObject(AlertsViewModel())
        .environmentObject(RoutesViewModel())
        .environmentObject(ExpensesViewModel())
}

struct DashboardView: View {
    @EnvironmentObject var tripsVM: TripsViewModel
    @EnvironmentObject var alertsVM: AlertsViewModel
    @EnvironmentObject var routesVM: RoutesViewModel
    @EnvironmentObject var expensesVM: ExpensesViewModel

    @State private var showAddTrip = false
    @State private var showReports = false
    @State private var animateStats = false
    @State private var currentTime = Date()

    let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        // Header
                        headerSection

                        // Main Status
                        mainStatusCard

                        // Quick stats row
                        quickStatsRow

                        // Quick Actions
                        quickActionsSection

                        // Today's Trips
                        todayTripsSection

                        // Active Alerts preview
                        if !alertsVM.alerts.filter({ !$0.isRead }).isEmpty {
                            alertsPreviewSection
                        }

                        // Progress
                        progressSection

                        Spacer().frame(height: 100)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
            }
            .navigationBarHidden(true)
            .onReceive(timer) { _ in currentTime = Date() }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                        animateStats = true
                    }
                }
            }
            .sheet(isPresented: $showAddTrip) {
                AddTripView()
            }
            .sheet(isPresented: $showReports) {
                ReportsView()
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting)
                    .font(.driveCaption())
                    .foregroundColor(.textMuted)
                Text("Drive Watch")
                    .font(.driveTitle(26))
                    .foregroundStyle(LinearGradient(
                        colors: [.textPrimary, .accentCyan.opacity(0.8)],
                        startPoint: .leading, endPoint: .trailing
                    ))
            }
            Spacer()
            ZStack {
                Circle().fill(Color.bgCard).frame(width: 44, height: 44)
                Image(systemName: "road.lanes")
                    .font(.system(size: 20))
                    .foregroundColor(.accentCyan)
                if alertsVM.unreadCount > 0 {
                    Text("\(alertsVM.unreadCount)")
                        .font(.driveCaption(9))
                        .foregroundColor(.white)
                        .frame(width: 16, height: 16)
                        .background(Color.accentRed)
                        .clipShape(Circle())
                        .offset(x: 14, y: -14)
                }
            }
        }
        .padding(.top, 8)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: currentTime)
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<21: return "Good evening"
        default: return "Good night"
        }
    }

    // MARK: - Main Status Card
    private var mainStatusCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(LinearGradient(
                    colors: [Color(hex: "#0C2E45"), Color.bgCard],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.accentCyan.opacity(0.2), lineWidth: 1)
                )

            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Road Status", systemImage: "antenna.radiowaves.left.and.right")
                        .font(.driveCaption())
                        .foregroundColor(.textMuted)

                    HStack(spacing: 8) {
                        Circle()
                            .fill(trafficColor)
                            .frame(width: 10, height: 10)
                            .shadow(color: trafficColor.opacity(0.8), radius: 4)
                        Text(trafficStatus)
                            .font(.driveHeadline(20))
                            .foregroundColor(.textPrimary)
                    }

                    Text("Updated just now")
                        .font(.driveCaption())
                        .foregroundColor(.textMuted)

                    Spacer().frame(height: 4)

                    HStack(spacing: 12) {
                        StatChip(label: "Routes", value: "\(routesVM.routes.count)", icon: "map.fill")
                        StatChip(label: "Trips today", value: "\(tripsVM.todayTrips.count)", icon: "car.fill")
                    }
                }
                .padding(20)

                Spacer()

                // Visual road indicator
                VStack(spacing: 4) {
                    ForEach(0..<5, id: \.self) { i in
                        Capsule()
                            .fill(i < 3 ? Color.accentGreen.opacity(0.8) : Color.bgCardAlt)
                            .frame(width: 6, height: CGFloat(20 + i * 8))
                            .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(Double(i) * 0.1), value: animateStats)
                    }
                }
                .padding(.trailing, 20)
            }
        }
        .frame(height: 200)
    }

    private var trafficStatus: String {
        let unread = alertsVM.alerts.filter { !$0.isRead }
        if unread.contains(where: { $0.severity == .critical }) { return "Heavy Traffic" }
        if unread.contains(where: { $0.severity == .warning }) { return "Moderate" }
        return "Roads Clear"
    }
    private var trafficColor: Color {
        let unread = alertsVM.alerts.filter { !$0.isRead }
        if unread.contains(where: { $0.severity == .critical }) { return .accentRed }
        if unread.contains(where: { $0.severity == .warning }) { return .accentYellow }
        return .accentGreen
    }

    // MARK: - Quick Stats
    private var quickStatsRow: some View {
        HStack(spacing: 12) {
            QuickStatCard(
                title: "This Week",
                value: String(format: "%.0f km", tripsVM.totalDistanceThisWeek),
                icon: "speedometer",
                color: .accentCyan,
                animating: animateStats
            )
            QuickStatCard(
                title: "Fuel Cost",
                value: String(format: "€%.2f", tripsVM.totalFuelThisWeek),
                icon: "fuelpump.fill",
                color: .accentOrange,
                animating: animateStats
            )
            QuickStatCard(
                title: "Avg Trip",
                value: String(format: "%.0f min", tripsVM.avgDurationThisWeek),
                icon: "clock.fill",
                color: .accentGreen,
                animating: animateStats
            )
        }
    }

    // MARK: - Quick Actions
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.driveHeadline())
                .foregroundColor(.textPrimary)

            HStack(spacing: 12) {
                QuickActionButton(icon: "plus.circle.fill", label: "Add Record", color: .accentCyan) {
                    showAddTrip = true
                }
                NavigationLink(destination: RouteComparisonView()) {
                    QuickActionContent(icon: "arrow.left.arrow.right.circle.fill", label: "Compare", color: .accentYellow)
                }
                .buttonStyle(.plain)
                QuickActionButton(icon: "chart.bar.fill", label: "Reports", color: .accentGreen) {
                    showReports = true
                }
            }
        }
    }

    // MARK: - Today's Trips
    private var todayTripsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Today")
                    .font(.driveHeadline())
                    .foregroundColor(.textPrimary)
                Spacer()
                NavigationLink(destination: TripsView()) {
                    Text("See all")
                        .font(.driveCaption())
                        .foregroundColor(.accentCyan)
                }
            }

            if tripsVM.todayTrips.isEmpty {
                EmptyStateCard(icon: "car.fill", message: "No trips recorded today")
            } else {
                ForEach(tripsVM.todayTrips.prefix(2)) { trip in
                    TripRowCard(trip: trip)
                }
            }
        }
    }

    // MARK: - Alerts Preview
    private var alertsPreviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Active Alerts", systemImage: "exclamationmark.triangle.fill")
                    .font(.driveHeadline())
                    .foregroundColor(.accentYellow)
                Spacer()
                NavigationLink(destination: AlertsView()) {
                    Text("View all")
                        .font(.driveCaption())
                        .foregroundColor(.accentCyan)
                }
            }

            ForEach(alertsVM.alerts.filter { !$0.isRead }.prefix(2)) { alert in
                AlertPreviewRow(alert: alert)
            }
        }
    }

    // MARK: - Progress
    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Weekly Progress")
                .font(.driveHeadline())
                .foregroundColor(.textPrimary)

            WeeklyBarChart(trips: tripsVM.thisWeekTrips)
                .frame(height: 120)
                .cardStyle()
                .padding(.horizontal, 0)
        }
    }
}

struct OfflineScreen: View {
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("ll_wv")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea()
                    .opacity(0.9)
                    .blur(radius: 2)
                
                Image("error_app")
                    .resizable()
                    .frame(width: 230, height: 200)
            }
        }
        .ignoresSafeArea()
    }
    
}

// MARK: - Subcomponents
struct StatChip: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundColor(.accentCyan)
            Text(value)
                .font(.driveCaption(11))
                .foregroundColor(.textPrimary)
            Text(label)
                .font(.driveCaption(10))
                .foregroundColor(.textMuted)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.bgCardAlt)
        .cornerRadius(8)
    }
}

struct QuickStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let animating: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(color)
            Text(value)
                .font(.driveMonospaced(14))
                .foregroundColor(.textPrimary)
                .scaleEffect(animating ? 1.0 : 0.8)
            Text(title)
                .font(.driveCaption(10))
                .foregroundColor(.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .cardStyle()
    }
}

struct QuickActionButton: View {
    let icon: String
    let label: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            QuickActionContent(icon: icon, label: label, color: color)
        }
    }
}

struct QuickActionContent: View {
    let icon: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundColor(color)
            Text(label)
                .font(.driveCaption(11))
                .foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(color.opacity(0.08))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.2), lineWidth: 1))
    }
}

struct EmptyStateCard: View {
    let icon: String
    let message: String

    var body: some View {
        HStack {
            Spacer()
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundColor(.textMuted)
                Text(message)
                    .font(.driveBody())
                    .foregroundColor(.textMuted)
            }
            .padding(24)
            Spacer()
        }
        .cardStyle()
    }
}

struct TripRowCard: View {
    let trip: Trip

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: trip.trafficLevel.icon)
                .font(.system(size: 18))
                .foregroundColor(trip.trafficLevel.color)
                .frame(width: 36, height: 36)
                .background(trip.trafficLevel.color.opacity(0.15))
                .cornerRadius(10)

            VStack(alignment: .leading, spacing: 2) {
                Text(trip.routeName)
                    .font(.driveHeadline(14))
                    .foregroundColor(.textPrimary)
                Text("\(trip.durationMinutes) min · \(String(format: "%.1f", trip.distanceKm)) km")
                    .font(.driveCaption())
                    .foregroundColor(.textMuted)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(trip.startTime, style: .time)
                    .font(.driveMonospaced(12))
                    .foregroundColor(.textSecondary)
                Text("€\(String(format: "%.2f", trip.fuelCostEur))")
                    .font(.driveCaption())
                    .foregroundColor(.accentOrange)
            }
        }
        .padding(14)
        .cardStyle()
    }
}

struct AlertPreviewRow: View {
    let alert: TrafficAlert

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: alert.severity.icon)
                .foregroundColor(alert.severity.color)
                .font(.system(size: 18))
                .frame(width: 36, height: 36)
                .background(alert.severity.color.opacity(0.15))
                .cornerRadius(10)

            VStack(alignment: .leading, spacing: 2) {
                Text(alert.title)
                    .font(.driveHeadline(13))
                    .foregroundColor(.textPrimary)
                    .lineLimit(1)
                Text("+\(alert.estimatedDelay) min delay")
                    .font(.driveCaption())
                    .foregroundColor(.textMuted)
            }
            Spacer()
        }
        .padding(12)
        .background(alert.severity.color.opacity(0.06))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(alert.severity.color.opacity(0.2), lineWidth: 1))
    }
}

struct WeeklyBarChart: View {
    let trips: [Trip]

    let days = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]

    func countFor(_ day: String) -> Int {
        let cal = Calendar.current
        let dayMap = ["Mon":2,"Tue":3,"Wed":4,"Thu":5,"Fri":6,"Sat":7,"Sun":1]
        guard let weekday = dayMap[day] else { return 0 }
        return trips.filter { cal.component(.weekday, from: $0.date) == weekday }.count
    }

    var maxCount: Int { max(days.map { countFor($0) }.max() ?? 1, 1) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(days, id: \.self) { day in
                let count = countFor(day)
                let height = max(CGFloat(count) / CGFloat(maxCount) * 70, 4)

                VStack(spacing: 6) {
                    if count > 0 {
                        Text("\(count)")
                            .font(.driveCaption(10))
                            .foregroundColor(.accentCyan)
                    } else {
                        Text("")
                            .font(.driveCaption(10))
                    }
                    RoundedRectangle(cornerRadius: 4)
                        .fill(count > 0 ? LinearGradient.cyanGradient : LinearGradient(colors: [Color.bgCardAlt], startPoint: .top, endPoint: .bottom))
                        .frame(height: height)
                    Text(day)
                        .font(.driveCaption(9))
                        .foregroundColor(.textMuted)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(16)
    }
}
