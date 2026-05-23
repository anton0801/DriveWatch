import SwiftUI

struct RouteComparisonView: View {
    @EnvironmentObject var routesVM: RoutesViewModel
    @EnvironmentObject var tripsVM: TripsViewModel

    @State private var selectedRouteA: Route? = nil
    @State private var selectedRouteB: Route? = nil
    @State private var showPickerA = false
    @State private var showPickerB = false
    @State private var compared = false
    @State private var animateComparison = false
    @State private var savedBest: Route? = nil
    @State private var showSavedConfirm = false

    var comparison: RouteComparison? {
        guard let a = selectedRouteA, let b = selectedRouteB else { return nil }
        return RouteComparison(
            routeA: a, routeB: b,
            tripsA: tripsVM.tripsFor(routeId: a.id),
            tripsB: tripsVM.tripsFor(routeId: b.id)
        )
    }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    headerSection

                    // Route selectors
                    HStack(spacing: 12) {
                        RouteSelectorCard(
                            label: "Route A",
                            route: selectedRouteA,
                            color: .accentCyan,
                            onTap: { showPickerA = true }
                        )
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.textMuted)
                        RouteSelectorCard(
                            label: "Route B",
                            route: selectedRouteB,
                            color: .accentYellow,
                            onTap: { showPickerB = true }
                        )
                    }

                    // Compare button
                    Button {
                        guard comparison != nil else { return }
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                            compared = true
                            animateComparison = false
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) {
                                animateComparison = true
                            }
                        }
                    } label: {
                        Label("Compare Routes", systemImage: "chart.bar.xaxis")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(selectedRouteA == nil || selectedRouteB == nil)
                    .opacity((selectedRouteA == nil || selectedRouteB == nil) ? 0.5 : 1.0)

                    // Comparison results
                    if compared, let comp = comparison {
                        comparisonResults(comp)
                    }

                    Spacer().frame(height: 100)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
        }
        .navigationTitle("Compare")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPickerA) {
            RoutePickerSheet(excluded: selectedRouteB) { selectedRouteA = $0 }
        }
        .sheet(isPresented: $showPickerB) {
            RoutePickerSheet(excluded: selectedRouteA) { selectedRouteB = $0 }
        }
        .alert("Best route saved!", isPresented: $showSavedConfirm) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("\(savedBest?.name ?? "") marked as favorite.")
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Route Comparison")
                .font(.driveTitle())
                .foregroundColor(.textPrimary)
            Text("Select two routes to compare performance")
                .font(.driveBody())
                .foregroundColor(.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func comparisonResults(_ comp: RouteComparison) -> some View {
        VStack(spacing: 14) {
            // Winner banner
            HStack {
                Image(systemName: "trophy.fill")
                    .foregroundColor(.accentYellow)
                Text("Best Route: \(comp.bestRoute.name)")
                    .font(.driveHeadline())
                    .foregroundColor(.textPrimary)
                Spacer()
            }
            .padding(14)
            .background(Color.accentYellow.opacity(0.1))
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.accentYellow.opacity(0.3), lineWidth: 1))
            .scaleEffect(animateComparison ? 1.0 : 0.9)
            .opacity(animateComparison ? 1.0 : 0)

            // Comparison table
            VStack(spacing: 0) {
                // Header row
                HStack {
                    Text("Metric").font(.driveCaption()).foregroundColor(.textMuted).frame(maxWidth: .infinity, alignment: .leading)
                    Text(comp.routeA.name).font(.driveCaption()).foregroundColor(.accentCyan).frame(maxWidth: .infinity)
                    Text(comp.routeB.name).font(.driveCaption()).foregroundColor(.accentYellow).frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.bgCardAlt)
                .cornerRadius(10)

                Spacer().frame(height: 2)

                // Rows
                ComparisonRow(
                    label: "Avg Duration",
                    valueA: String(format: "%.0f min", comp.avgDurationA),
                    valueB: String(format: "%.0f min", comp.avgDurationB),
                    winnerA: comp.avgDurationA <= comp.avgDurationB,
                    animated: animateComparison,
                    delay: 0.1
                )
                ComparisonRow(
                    label: "Distance",
                    valueA: String(format: "%.1f km", comp.routeA.distanceKm),
                    valueB: String(format: "%.1f km", comp.routeB.distanceKm),
                    winnerA: comp.routeA.distanceKm <= comp.routeB.distanceKm,
                    animated: animateComparison,
                    delay: 0.2
                )
                ComparisonRow(
                    label: "Avg Fuel Cost",
                    valueA: String(format: "€%.2f", comp.avgFuelA),
                    valueB: String(format: "€%.2f", comp.avgFuelB),
                    winnerA: comp.avgFuelA <= comp.avgFuelB,
                    animated: animateComparison,
                    delay: 0.3
                )
                ComparisonRow(
                    label: "Trips Logged",
                    valueA: "\(comp.tripsA.count)",
                    valueB: "\(comp.tripsB.count)",
                    winnerA: comp.tripsA.count >= comp.tripsB.count,
                    animated: animateComparison,
                    delay: 0.4
                )
            }

            // Bar comparison chart
            VStack(spacing: 10) {
                Text("Duration Comparison")
                    .font(.driveHeadline(14))
                    .foregroundColor(.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                let maxVal = max(comp.avgDurationA, comp.avgDurationB, 1)

                VStack(spacing: 8) {
                    BarCompareRow(label: comp.routeA.name, value: comp.avgDurationA, max: maxVal,
                                  color: .accentCyan, unit: "min", animated: animateComparison, delay: 0.15)
                    BarCompareRow(label: comp.routeB.name, value: comp.avgDurationB, max: maxVal,
                                  color: .accentYellow, unit: "min", animated: animateComparison, delay: 0.3)
                }
            }
            .padding(14)
            .cardStyle()
            .offset(y: animateComparison ? 0 : 20)
            .opacity(animateComparison ? 1 : 0)

            // Save Best button
            Button {
                routesVM.toggleFavorite(comp.bestRoute)
                savedBest = comp.bestRoute
                showSavedConfirm = true
            } label: {
                Label("Save Best Route (\(comp.bestRoute.name))", systemImage: "star.fill")
            }
            .buttonStyle(SecondaryButtonStyle())
            .offset(y: animateComparison ? 0 : 20)
            .opacity(animateComparison ? 1 : 0)
        }
    }
}

struct RouteSelectorCard: View {
    let label: String
    let route: Route?
    let color: Color
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(label)
                        .font(.driveCaption())
                        .foregroundColor(.textMuted)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11))
                        .foregroundColor(color)
                }
                if let route = route {
                    Text(route.name)
                        .font(.driveHeadline(13))
                        .foregroundColor(.textPrimary)
                        .lineLimit(2)
                    Text(String(format: "%.1f km", route.distanceKm))
                        .font(.driveCaption())
                        .foregroundColor(color)
                } else {
                    Text("Select route")
                        .font(.driveBody())
                        .foregroundColor(.textMuted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color.bgCard)
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(route != nil ? color.opacity(0.4) : Color.bgCardAlt, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct ComparisonRow: View {
    let label: String
    let valueA: String
    let valueB: String
    let winnerA: Bool
    let animated: Bool
    let delay: Double

    var body: some View {
        HStack {
            Text(label)
                .font(.driveCaption())
                .foregroundColor(.textMuted)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 4) {
                if winnerA { Image(systemName: "checkmark").font(.system(size: 9)).foregroundColor(.accentGreen) }
                Text(valueA)
                    .font(.driveMonospaced(12))
                    .foregroundColor(winnerA ? .accentGreen : .textSecondary)
            }
            .frame(maxWidth: .infinity)

            HStack(spacing: 4) {
                if !winnerA { Image(systemName: "checkmark").font(.system(size: 9)).foregroundColor(.accentGreen) }
                Text(valueB)
                    .font(.driveMonospaced(12))
                    .foregroundColor(!winnerA ? .accentGreen : .textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.bgCard)
        .cornerRadius(8)
        .offset(x: animated ? 0 : -20)
        .opacity(animated ? 1 : 0)
        .animation(.spring(response: 0.4, dampingFraction: 0.75).delay(delay), value: animated)
    }
}

struct BarCompareRow: View {
    let label: String
    let value: Double
    let max: Double
    let color: Color
    let unit: String
    let animated: Bool
    let delay: Double

    var body: some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.driveCaption(11))
                .foregroundColor(.textMuted)
                .frame(width: 80, alignment: .leading)
                .lineLimit(2)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.bgCardAlt)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: animated ? geo.size.width * CGFloat(value / max) : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.75).delay(delay), value: animated)
                }
            }
            .frame(height: 12)

            Text(String(format: "%.0f \(unit)", value))
                .font(.driveMonospaced(12))
                .foregroundColor(color)
                .frame(width: 52, alignment: .trailing)
        }
    }
}

// MARK: - Route Picker Sheet
struct RoutePickerSheet: View {
    @EnvironmentObject var routesVM: RoutesViewModel
    @Environment(\.presentationMode) var presentationMode
    let excluded: Route?
    let onSelect: (Route) -> Void

    var available: [Route] {
        routesVM.routes.filter { $0.id != excluded?.id }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                List {
                    ForEach(available) { route in
                        Button {
                            onSelect(route)
                            presentationMode.wrappedValue.dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: route.category.icon)
                                    .foregroundColor(route.category.color)
                                    .frame(width: 36, height: 36)
                                    .background(route.category.color.opacity(0.15))
                                    .cornerRadius(10)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(route.name).font(.driveHeadline(14)).foregroundColor(.textPrimary)
                                    Text(String(format: "%.1f km · %d min", route.distanceKm, route.avgDurationMinutes))
                                        .font(.driveCaption()).foregroundColor(.textMuted)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowBackground(Color.bgCard)
                    }
                }
                .listStyle(.plain)
                .background(Color.bgPrimary)
            }
            .navigationTitle("Select Route")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(leading: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            }.foregroundColor(.accentCyan))
        }
    }
}
