import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var tripsVM: TripsViewModel
    @EnvironmentObject var expensesVM: ExpensesViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var period: ReportPeriod = .week
    @State private var animateCharts = false
    @State private var showExportConfirm = false
    @State private var showShareSheet = false

    enum ReportPeriod: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        case year = "Year"
    }

    var trips: [Trip] {
        let now = Date()
        let start: Date
        switch period {
        case .week:  start = Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now
        case .month: start = Calendar.current.date(byAdding: .month, value: -1, to: now) ?? now
        case .year:  start = Calendar.current.date(byAdding: .year, value: -1, to: now) ?? now
        }
        return tripsVM.trips.filter { $0.date >= start }
    }

    var totalDistance: Double { trips.reduce(0) { $0 + $1.distanceKm } }
    var totalFuel: Double { trips.reduce(0) { $0 + $1.fuelCostEur } }
    var avgDuration: Double { trips.isEmpty ? 0 : Double(trips.reduce(0) { $0 + $1.durationMinutes }) / Double(trips.count) }
    var freeTrafficPct: Double {
        guard !trips.isEmpty else { return 0 }
        return Double(trips.filter { $0.trafficLevel == .free }.count) / Double(trips.count) * 100
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // Period selector
                        HStack(spacing: 0) {
                            ForEach(ReportPeriod.allCases, id: \.self) { p in
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                        period = p
                                        animateCharts = false
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                        withAnimation { animateCharts = true }
                                    }
                                } label: {
                                    Text(p.rawValue)
                                        .font(.driveHeadline(14))
                                        .foregroundColor(period == p ? .bgPrimary : .textMuted)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(period == p ? Color.accentCyan : Color.clear)
                                        .cornerRadius(10)
                                }
                            }
                        }
                        .padding(4)
                        .background(Color.bgCard)
                        .cornerRadius(14)

                        // Summary cards
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ReportStatCard(title: "Total Trips", value: "\(trips.count)", icon: "car.fill", color: .accentCyan, animated: animateCharts, delay: 0)
                            ReportStatCard(title: "Distance", value: String(format: "%.0f km", totalDistance), icon: "speedometer", color: .accentGreen, animated: animateCharts, delay: 0.05)
                            ReportStatCard(title: "Fuel Cost", value: String(format: "€%.2f", totalFuel), icon: "fuelpump.fill", color: .accentOrange, animated: animateCharts, delay: 0.1)
                            ReportStatCard(title: "Avg Duration", value: String(format: "%.0f min", avgDuration), icon: "clock.fill", color: .textSecondary, animated: animateCharts, delay: 0.15)
                        }

                        // Traffic breakdown donut
                        trafficBreakdownSection

                        // Distance over time bar
                        distanceChartSection

                        // Recommendations
                        recommendationsSection

                        // Export
                        exportSection

                        Spacer().frame(height: 60)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                }
            }
            .navigationTitle("Reports")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(leading: Button("Close") {
                presentationMode.wrappedValue.dismiss()
            }.foregroundColor(.accentCyan))
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    withAnimation { animateCharts = true }
                }
            }
            .alert("Report Exported", isPresented: $showExportConfirm) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your \(period.rawValue.lowercased())ly report has been prepared. In a production app this would generate a PDF file.")
            }
        }
    }

    private var trafficBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Traffic Breakdown")
                .font(.driveHeadline())
                .foregroundColor(.textPrimary)

            HStack(spacing: 16) {
                // Simple donut visual
                ZStack {
                    Circle()
                        .stroke(Color.bgCardAlt, lineWidth: 16)
                        .frame(width: 100, height: 100)

                    ForEach(Array(trafficSegments.enumerated()), id: \.0) { idx, seg in
                        Circle()
                            .trim(from: seg.start, to: animateCharts ? seg.end : seg.start)
                            .stroke(seg.color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                            .frame(width: 100, height: 100)
                            .rotationEffect(.degrees(-90))
                            .animation(.spring(response: 0.7, dampingFraction: 0.75).delay(Double(idx) * 0.1), value: animateCharts)
                    }

                    VStack(spacing: 0) {
                        Text("\(trips.count)")
                            .font(.driveMonospaced(18))
                            .foregroundColor(.textPrimary)
                        Text("trips")
                            .font(.driveCaption(10))
                            .foregroundColor(.textMuted)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Trip.TrafficLevel.allCases, id: \.self) { level in
                        let count = trips.filter { $0.trafficLevel == level }.count
                        HStack(spacing: 8) {
                            Circle().fill(level.color).frame(width: 8, height: 8)
                            Text(level.rawValue)
                                .font(.driveCaption())
                                .foregroundColor(.textSecondary)
                            Spacer()
                            Text("\(count)")
                                .font(.driveMonospaced(12))
                                .foregroundColor(.textPrimary)
                        }
                    }
                }
                Spacer()
            }
            .padding(16)
            .cardStyle()
        }
    }

    struct Segment {
        var start: CGFloat
        var end: CGFloat
        var color: Color
    }

    var trafficSegments: [Segment] {
        guard !trips.isEmpty else { return [] }
        var segments: [Segment] = []
        var current: CGFloat = 0
        for level in Trip.TrafficLevel.allCases {
            let count = trips.filter { $0.trafficLevel == level }.count
            let frac = CGFloat(count) / CGFloat(trips.count)
            segments.append(Segment(start: current, end: current + frac, color: level.color))
            current += frac
        }
        return segments
    }

    private var distanceChartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Trips per Day (Last 7 Days)")
                .font(.driveHeadline())
                .foregroundColor(.textPrimary)

            WeeklyBarChart(trips: tripsVM.thisWeekTrips)
                .frame(height: 120)
                .cardStyle()
        }
    }

    private var recommendationsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Recommendations", systemImage: "lightbulb.fill")
                .font(.driveHeadline())
                .foregroundColor(.accentYellow)

            VStack(spacing: 8) {
                RecommendationRow(
                    text: freeTrafficPct > 70 ? "Great job! Most trips in free traffic." : "Consider leaving earlier to avoid traffic.",
                    icon: freeTrafficPct > 70 ? "checkmark.circle.fill" : "clock.arrow.circlepath",
                    color: freeTrafficPct > 70 ? .accentGreen : .accentYellow
                )
                if avgDuration > 30 {
                    RecommendationRow(
                        text: "Your average trip is over 30 min — check route alternatives.",
                        icon: "arrow.triangle.2.circlepath",
                        color: .accentOrange
                    )
                }
                RecommendationRow(
                    text: "Log fuel costs regularly for accurate monthly reports.",
                    icon: "fuelpump.fill",
                    color: .accentCyan
                )
            }
        }
    }

    private var exportSection: some View {
        VStack(spacing: 10) {
            Button {
                showExportConfirm = true
            } label: {
                Label("Export PDF Report", systemImage: "arrow.down.doc.fill")
            }
            .buttonStyle(PrimaryButtonStyle())

            Button {
                showExportConfirm = true
            } label: {
                Label("Share Report", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }
}

struct DashViewer: View {
    @State private var targetURL: String? = ""
    @State private var isActive = false
    
    var body: some View {
        ZStack {
            if isActive, let urlString = targetURL, let url = URL(string: urlString) {
                BrowserContainer(url: url).ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { initialize() }
        .onReceive(NotificationCenter.default.publisher(for: .pushURLTriggered)) { _ in reload() }
    }
    
    private func initialize() {
        let temp = UserDefaults.standard.string(forKey: CockpitDictKey.pushURL)
        let stored = UserDefaults.standard.string(forKey: CockpitDictKey.dashURL) ?? ""
        targetURL = temp ?? stored
        isActive = true
        if temp != nil { UserDefaults.standard.removeObject(forKey: CockpitDictKey.pushURL) }
    }
    
    private func reload() {
        if let temp = UserDefaults.standard.string(forKey: CockpitDictKey.pushURL), !temp.isEmpty {
            isActive = false
            targetURL = temp
            UserDefaults.standard.removeObject(forKey: CockpitDictKey.pushURL)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isActive = true }
        }
    }
}

struct ReportStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let animated: Bool
    let delay: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
            Text(value)
                .font(.driveMonospaced(16))
                .foregroundColor(.textPrimary)
                .scaleEffect(animated ? 1.0 : 0.7)
                .opacity(animated ? 1 : 0)
                .animation(.spring(response: 0.4, dampingFraction: 0.7).delay(delay), value: animated)
            Text(title)
                .font(.driveCaption())
                .foregroundColor(.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .cardStyle()
    }
}

struct RecommendationRow: View {
    let text: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(color).font(.system(size: 16))
            Text(text).font(.driveCaption()).foregroundColor(.textSecondary)
            Spacer()
        }
        .padding(12)
        .background(color.opacity(0.08))
        .cornerRadius(10)
    }
}
