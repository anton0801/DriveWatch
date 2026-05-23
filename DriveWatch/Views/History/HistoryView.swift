import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var tripsVM: TripsViewModel
    @EnvironmentObject var expensesVM: ExpensesViewModel
    @EnvironmentObject var alertsVM: AlertsViewModel

    @State private var selectedTab: HistoryTab = .trips
    @State private var selectedMonth: Int = Calendar.current.component(.month, from: Date())
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var showCalendar = false

    enum HistoryTab: String, CaseIterable {
        case trips = "Trips"
        case expenses = "Expenses"
        case alerts = "Alerts"
    }

    var filteredTrips: [Trip] {
        tripsVM.trips.filter {
            let c = Calendar.current.dateComponents([.month, .year], from: $0.date)
            return c.month == selectedMonth && c.year == selectedYear
        }.sorted { $0.date > $1.date }
    }

    var filteredExpenses: [ExpenseNote] {
        expensesVM.expenses.filter {
            let c = Calendar.current.dateComponents([.month, .year], from: $0.date)
            return c.month == selectedMonth && c.year == selectedYear
        }.sorted { $0.date > $1.date }
    }

    var filteredAlerts: [TrafficAlert] {
        alertsVM.alerts.filter {
            let c = Calendar.current.dateComponents([.month, .year], from: $0.createdAt)
            return c.month == selectedMonth && c.year == selectedYear
        }.sorted { $0.createdAt > $1.createdAt }
    }

    let months = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("History")
                            .font(.driveTitle())
                            .foregroundColor(.textPrimary)
                        Spacer()
                        Button { showCalendar.toggle() } label: {
                            Label(monthLabel, systemImage: "calendar")
                                .font(.driveCaption())
                                .foregroundColor(.accentCyan)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.bgCard)
                                .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 8)

                    // Month picker (inline)
                    if showCalendar {
                        VStack(spacing: 10) {
                            // Year selector
                            HStack {
                                Button { selectedYear -= 1 } label: {
                                    Image(systemName: "chevron.left").foregroundColor(.accentCyan)
                                }
                                Spacer()
                                Text("\(selectedYear)")
                                    .font(.driveHeadline())
                                    .foregroundColor(.textPrimary)
                                Spacer()
                                Button { selectedYear += 1 } label: {
                                    Image(systemName: "chevron.right").foregroundColor(.accentCyan)
                                }
                            }
                            .padding(.horizontal, 20)

                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                                ForEach(1...12, id: \.self) { month in
                                    Button {
                                        withAnimation { selectedMonth = month }
                                    } label: {
                                        Text(months[month-1])
                                            .font(.driveCaption(11))
                                            .foregroundColor(selectedMonth == month ? .bgPrimary : .textSecondary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 6)
                                            .background(selectedMonth == month ? Color.accentCyan : Color.bgCard)
                                            .cornerRadius(8)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                        .padding(.vertical, 10)
                        .background(Color.bgCard.opacity(0.5))
                        .cornerRadius(14)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    // Tab switcher
                    HStack(spacing: 0) {
                        ForEach(HistoryTab.allCases, id: \.self) { tab in
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                    selectedTab = tab
                                }
                            } label: {
                                Text(tab.rawValue)
                                    .font(.driveHeadline(14))
                                    .foregroundColor(selectedTab == tab ? .accentCyan : .textMuted)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(selectedTab == tab ? Color.accentCyan.opacity(0.12) : Color.clear)
                                    .cornerRadius(10)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)

                    // Content
                    ScrollView {
                        VStack(spacing: 10) {
                            switch selectedTab {
                            case .trips:
                                if filteredTrips.isEmpty {
                                    EmptyStateCard(icon: "car.fill", message: "No trips in \(monthLabel)")
                                } else {
                                    monthSummaryCard
                                    ForEach(filteredTrips) { trip in
                                        FullTripCard(trip: trip)
                                    }
                                }
                            case .expenses:
                                if filteredExpenses.isEmpty {
                                    EmptyStateCard(icon: "eurosign.circle", message: "No expenses in \(monthLabel)")
                                } else {
                                    expenseSummaryCard
                                    ForEach(filteredExpenses) { expense in
                                        ExpenseHistoryCard(expense: expense)
                                    }
                                }
                            case .alerts:
                                if filteredAlerts.isEmpty {
                                    EmptyStateCard(icon: "checkmark.circle.fill", message: "No alerts in \(monthLabel)")
                                } else {
                                    ForEach(filteredAlerts) { alert in
                                        AlertDetailCard(alert: alert,
                                                        onMarkRead: { alertsVM.markRead(alert) },
                                                        onDelete: { alertsVM.delete(alert) })
                                    }
                                }
                            }
                            Spacer().frame(height: 100)
                        }
                        .padding(.horizontal, 16)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
    }

    private var monthLabel: String {
        "\(months[selectedMonth-1]) \(selectedYear)"
    }

    private var monthSummaryCard: some View {
        HStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("\(filteredTrips.count)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.accentCyan)
                Text("Trips").font(.driveCaption()).foregroundColor(.textMuted)
            }
            .frame(maxWidth: .infinity)

            Divider().frame(height: 40).background(Color.bgCardAlt)

            VStack(spacing: 4) {
                Text(String(format: "%.0f", filteredTrips.reduce(0) { $0 + $1.distanceKm }))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.accentGreen)
                Text("km").font(.driveCaption()).foregroundColor(.textMuted)
            }
            .frame(maxWidth: .infinity)

            Divider().frame(height: 40).background(Color.bgCardAlt)

            VStack(spacing: 4) {
                Text(String(format: "€%.0f", filteredTrips.reduce(0) { $0 + $1.fuelCostEur }))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.accentOrange)
                Text("Fuel").font(.driveCaption()).foregroundColor(.textMuted)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 16)
        .cardStyle()
    }

    private var expenseSummaryCard: some View {
        let total = filteredExpenses.reduce(0) { $0 + $1.amount }
        return HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Total Expenses")
                    .font(.driveCaption())
                    .foregroundColor(.textMuted)
                Text("€\(String(format: "%.2f", total))")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.accentOrange)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(filteredExpenses.count) records")
                    .font(.driveCaption())
                    .foregroundColor(.textMuted)
                Text(monthLabel)
                    .font(.driveHeadline(14))
                    .foregroundColor(.textSecondary)
            }
        }
        .padding(16)
        .cardStyle()
    }
}

struct ExpenseHistoryCard: View {
    let expense: ExpenseNote

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: expense.category.icon)
                .font(.system(size: 18))
                .foregroundColor(expense.category.color)
                .frame(width: 40, height: 40)
                .background(expense.category.color.opacity(0.15))
                .cornerRadius(12)

            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title)
                    .font(.driveHeadline(14))
                    .foregroundColor(.textPrimary)
                HStack(spacing: 6) {
                    Text(expense.category.rawValue)
                        .font(.driveCaption())
                        .foregroundColor(.textMuted)
                    if !expense.notes.isEmpty {
                        Text("·").foregroundColor(.textMuted)
                        Text(expense.notes)
                            .font(.driveCaption())
                            .foregroundColor(.textMuted)
                            .lineLimit(1)
                    }
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("€\(String(format: "%.2f", expense.amount))")
                    .font(.driveMonospaced(14))
                    .foregroundColor(.accentOrange)
                Text(expense.date, style: .date)
                    .font(.driveCaption(10))
                    .foregroundColor(.textMuted)
            }
        }
        .padding(14)
        .cardStyle()
    }
}
