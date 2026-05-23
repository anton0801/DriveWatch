import SwiftUI

struct RoutesView: View {
    @EnvironmentObject var routesVM: RoutesViewModel
    @EnvironmentObject var tripsVM: TripsViewModel
    @State private var showAddRoute = false
    @State private var routeToEdit: Route? = nil
    @State private var routeToDelete: Route? = nil
    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Search + filter header
                    headerSection

                    if routesVM.filtered.isEmpty {
                        Spacer()
                        EmptyStateCard(icon: "map.fill", message: "No routes found")
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(routesVM.filtered) { route in
                                    NavigationLink(destination: RouteDetailView(route: route)) {
                                        RouteCard(route: route,
                                                  tripCount: tripsVM.tripsFor(routeId: route.id).count,
                                                  onEdit: { routeToEdit = route },
                                                  onDelete: {
                                                      routeToDelete = route
                                                      showDeleteConfirm = true
                                                  },
                                                  onFavorite: { routesVM.toggleFavorite(route) })
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                            .padding(.bottom, 100)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showAddRoute) {
                AddEditRouteView(route: nil) { routesVM.add($0) }
            }
            .sheet(item: $routeToEdit) { route in
                AddEditRouteView(route: route) { updated in
                    routesVM.update(updated)
                }
            }
            .alert("Delete Route", isPresented: $showDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    if let r = routeToDelete { routesVM.delete(r) }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This route and its data will be permanently deleted.")
            }
        }
        .navigationViewStyle(.stack)
    }

    private var headerSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Routes")
                    .font(.driveTitle())
                    .foregroundColor(.textPrimary)
                Spacer()
                Button { showAddRoute = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.accentCyan)
                }
            }

            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.textMuted)
                TextField("Search routes...", text: $routesVM.searchText)
                    .foregroundColor(.textPrimary)
                    .font(.driveBody())
                if !routesVM.searchText.isEmpty {
                    Button { routesVM.searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(.textMuted)
                    }
                }
            }
            .padding(10)
            .background(Color.bgCard)
            .cornerRadius(12)

            // Category filter
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    CategoryChip(label: "All", isSelected: routesVM.selectedCategory == nil) {
                        routesVM.selectedCategory = nil
                    }
                    ForEach(Route.RouteCategory.allCases, id: \.self) { cat in
                        CategoryChip(label: cat.rawValue, icon: cat.icon, color: cat.color,
                                     isSelected: routesVM.selectedCategory == cat) {
                            routesVM.selectedCategory = routesVM.selectedCategory == cat ? nil : cat
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }
}

struct CategoryChip: View {
    let label: String
    var icon: String? = nil
    var color: Color = .accentCyan
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 11))
                }
                Text(label)
                    .font(.driveCaption())
            }
            .foregroundColor(isSelected ? .bgPrimary : .textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? color : Color.bgCard)
            .cornerRadius(20)
        }
    }
}

struct RouteCard: View {
    let route: Route
    let tripCount: Int
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onFavorite: () -> Void

    @State private var expanded = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                // Category icon
                Image(systemName: route.category.icon)
                    .font(.system(size: 18))
                    .foregroundColor(route.category.color)
                    .frame(width: 42, height: 42)
                    .background(route.category.color.opacity(0.15))
                    .cornerRadius(12)

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(route.name)
                            .font(.driveHeadline(15))
                            .foregroundColor(.textPrimary)
                        if route.isFavorite {
                            Image(systemName: "star.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.accentYellow)
                        }
                    }
                    Text("\(route.startPoint) → \(route.endPoint)")
                        .font(.driveCaption())
                        .foregroundColor(.textMuted)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(route.avgDurationMinutes) min")
                        .font(.driveMonospaced(13))
                        .foregroundColor(.accentCyan)
                    Text(String(format: "%.1f km", route.distanceKm))
                        .font(.driveCaption())
                        .foregroundColor(.textMuted)
                }
            }

            if expanded {
                Divider().background(Color.bgCardAlt).padding(.vertical, 10)

                VStack(spacing: 8) {
                    if !route.notes.isEmpty {
                        HStack {
                            Image(systemName: "note.text")
                                .foregroundColor(.textMuted)
                            Text(route.notes)
                                .font(.driveCaption())
                                .foregroundColor(.textSecondary)
                            Spacer()
                        }
                    }

                    HStack {
                        Label("\(tripCount) trips", systemImage: "car.fill")
                            .font(.driveCaption())
                            .foregroundColor(.textMuted)
                        Spacer()

                        HStack(spacing: 12) {
                            Button(action: onFavorite) {
                                Image(systemName: route.isFavorite ? "star.fill" : "star")
                                    .foregroundColor(route.isFavorite ? .accentYellow : .textMuted)
                            }
                            Button(action: onEdit) {
                                Image(systemName: "pencil")
                                    .foregroundColor(.accentCyan)
                            }
                            Button(action: onDelete) {
                                Image(systemName: "trash")
                                    .foregroundColor(.accentRed)
                            }
                        }
                        .font(.system(size: 16))
                    }
                }
                .padding(.horizontal, 4)
            }

            // Expand toggle
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { expanded.toggle() }
            } label: {
                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 12))
                    .foregroundColor(.textMuted)
                    .padding(.top, expanded ? 4 : 0)
            }
        }
        .padding(14)
        .cardStyle()
    }
}

// MARK: - Add/Edit Route
struct AddEditRouteView: View {
    let route: Route?
    let onSave: (Route) -> Void
    @Environment(\.presentationMode) var presentationMode

    @State private var name: String
    @State private var startPoint: String
    @State private var endPoint: String
    @State private var distanceKm: String
    @State private var avgDuration: String
    @State private var category: Route.RouteCategory
    @State private var notes: String
    @State private var showValidation = false

    init(route: Route?, onSave: @escaping (Route) -> Void) {
        self.route = route
        self.onSave = onSave
        _name = State(initialValue: route?.name ?? "")
        _startPoint = State(initialValue: route?.startPoint ?? "")
        _endPoint = State(initialValue: route?.endPoint ?? "")
        _distanceKm = State(initialValue: route != nil ? String(format: "%.1f", route!.distanceKm) : "")
        _avgDuration = State(initialValue: route != nil ? "\(route!.avgDurationMinutes)" : "")
        _category = State(initialValue: route?.category ?? .work)
        _notes = State(initialValue: route?.notes ?? "")
    }

    var isValid: Bool { !name.isEmpty && !startPoint.isEmpty && !endPoint.isEmpty }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 16) {
                        // Fields
                        Group {
                            DWTextField(placeholder: "Route name", text: $name, icon: "tag.fill")
                            DWTextField(placeholder: "Start point", text: $startPoint, icon: "location.fill")
                            DWTextField(placeholder: "End point", text: $endPoint, icon: "mappin.circle.fill")
                            DWTextField(placeholder: "Distance (km)", text: $distanceKm, icon: "ruler.fill", keyboard: .decimalPad)
                            DWTextField(placeholder: "Avg duration (min)", text: $avgDuration, icon: "clock.fill", keyboard: .numberPad)
                        }

                        // Category picker
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Category").font(.driveCaption()).foregroundColor(.textMuted)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(Route.RouteCategory.allCases, id: \.self) { cat in
                                        Button {
                                            withAnimation { category = cat }
                                        } label: {
                                            Label(cat.rawValue, systemImage: cat.icon)
                                                .font(.driveCaption())
                                                .foregroundColor(category == cat ? .bgPrimary : cat.color)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 8)
                                                .background(category == cat ? cat.color : cat.color.opacity(0.12))
                                                .cornerRadius(20)
                                        }
                                    }
                                }
                            }
                        }

                        // Notes
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Notes").font(.driveCaption()).foregroundColor(.textMuted)
                            TextEditor(text: $notes)
                                .foregroundColor(.textPrimary)
                                .font(.driveBody())
                                .scrollContentBackground(.hidden)
                                .frame(height: 80)
                                .padding(10)
                                .background(Color.bgCard)
                                .cornerRadius(12)
                        }

                        if showValidation && !isValid {
                            Text("Please fill in name, start, and end point.")
                                .font(.driveCaption())
                                .foregroundColor(.accentRed)
                        }

                        Button("Save Route") { save() }
                            .buttonStyle(PrimaryButtonStyle())

                        Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    .padding(20)
                }
            }
            .navigationTitle(route == nil ? "New Route" : "Edit Route")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarHidden(true)
        }
    }

    private func save() {
        showValidation = true
        guard isValid else { return }
        var r = route ?? Route(name: "", startPoint: "", endPoint: "", distanceKm: 0, avgDurationMinutes: 0, category: .other, notes: "")
        r.name = name.trimmingCharacters(in: .whitespaces)
        r.startPoint = startPoint.trimmingCharacters(in: .whitespaces)
        r.endPoint = endPoint.trimmingCharacters(in: .whitespaces)
        r.distanceKm = Double(distanceKm) ?? 0
        r.avgDurationMinutes = Int(avgDuration) ?? 0
        r.category = category
        r.notes = notes
        onSave(r)
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Route Detail View
struct RouteDetailView: View {
    @EnvironmentObject var routesVM: RoutesViewModel
    @EnvironmentObject var tripsVM: TripsViewModel
    let route: Route

    @State private var showEdit = false

    var relatedTrips: [Trip] { tripsVM.tripsFor(routeId: route.id) }
    var currentRoute: Route { routesVM.routes.first(where: { $0.id == route.id }) ?? route }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    // Header card
                    VStack(spacing: 12) {
                        HStack {
                            Image(systemName: currentRoute.category.icon)
                                .font(.system(size: 28))
                                .foregroundColor(currentRoute.category.color)
                            Spacer()
                            StatusBadge(text: currentRoute.category.rawValue, color: currentRoute.category.color)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(currentRoute.name)
                                .font(.driveTitle(22))
                                .foregroundColor(.textPrimary)
                            Text("\(currentRoute.startPoint) → \(currentRoute.endPoint)")
                                .font(.driveBody())
                                .foregroundColor(.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        HStack(spacing: 16) {
                            DetailStat(label: "Distance", value: String(format: "%.1f km", currentRoute.distanceKm), icon: "ruler")
                            DetailStat(label: "Avg Time", value: "\(currentRoute.avgDurationMinutes) min", icon: "clock")
                            DetailStat(label: "Trips", value: "\(relatedTrips.count)", icon: "car")
                        }
                    }
                    .padding(16)
                    .cardStyle()

                    if !currentRoute.notes.isEmpty {
                        HStack {
                            Image(systemName: "note.text").foregroundColor(.textMuted)
                            Text(currentRoute.notes).font(.driveBody()).foregroundColor(.textSecondary)
                            Spacer()
                        }
                        .padding(14)
                        .cardStyle()
                    }

                    // Action buttons
                    HStack(spacing: 12) {
                        Button { showEdit = true } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        Button { routesVM.markUsed(currentRoute) } label: {
                            Label("Use Route", systemImage: "car.fill")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }

                    // Related trips
                    if !relatedTrips.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Recent Trips")
                                .font(.driveHeadline())
                                .foregroundColor(.textPrimary)
                            ForEach(relatedTrips.prefix(5)) { trip in
                                TripRowCard(trip: trip)
                            }
                        }
                    }

                    Spacer().frame(height: 100)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
        .navigationTitle(currentRoute.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showEdit) {
            AddEditRouteView(route: currentRoute) { routesVM.update($0) }
        }
    }
}

struct DetailStat: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 16)).foregroundColor(.accentCyan)
            Text(value).font(.driveMonospaced(13)).foregroundColor(.textPrimary)
            Text(label).font(.driveCaption(10)).foregroundColor(.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.bgCardAlt)
        .cornerRadius(10)
    }
}

// MARK: - Shared TextField
struct DWTextField: View {
    let placeholder: String
    @Binding var text: String
    var icon: String = "textformat"
    var keyboard: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(.accentCyan)
                .frame(width: 20)
            TextField(placeholder, text: $text)
                .foregroundColor(.textPrimary)
                .font(.driveBody())
                .keyboardType(keyboard)
        }
        .padding(12)
        .background(Color.bgCard)
        .cornerRadius(12)
    }
}
