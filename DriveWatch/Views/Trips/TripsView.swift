import SwiftUI

struct TripsView: View {
    @EnvironmentObject var tripsVM: TripsViewModel
    @EnvironmentObject var routesVM: RoutesViewModel
    @State private var showAddTrip = false
    @State private var tripToEdit: Trip? = nil

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("Trips")
                            .font(.driveTitle())
                            .foregroundColor(.textPrimary)
                        Spacer()
                        Button { showAddTrip = true } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.accentCyan)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 8)

                    // Filter row
                    HStack(spacing: 10) {
                        Text("Traffic:")
                            .font(.driveCaption())
                            .foregroundColor(.textMuted)
                        ForEach([nil] + Trip.TrafficLevel.allCases.map(Optional.init), id: \.self) { level in
                            Button {
                                withAnimation { tripsVM.filterTraffic = level }
                            } label: {
                                if let l = level {
                                    Text(l.rawValue)
                                        .font(.driveCaption())
                                        .foregroundColor(tripsVM.filterTraffic == l ? .bgPrimary : l.color)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(tripsVM.filterTraffic == l ? l.color : l.color.opacity(0.15))
                                        .cornerRadius(16)
                                } else {
                                    Text("All")
                                        .font(.driveCaption())
                                        .foregroundColor(tripsVM.filterTraffic == nil ? .bgPrimary : .textMuted)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(tripsVM.filterTraffic == nil ? Color.accentCyan : Color.bgCard)
                                        .cornerRadius(16)
                                }
                            }
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)

                    if tripsVM.filtered.isEmpty {
                        Spacer()
                        EmptyStateCard(icon: "car.fill", message: "No trips recorded yet")
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 10) {
                                ForEach(tripsVM.filtered) { trip in
                                    NavigationLink(destination: TripDetailView(trip: trip)) {
                                        FullTripCard(trip: trip)
                                    }
                                    .buttonStyle(.plain)
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            tripsVM.delete(trip)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                        Button {
                                            tripToEdit = trip
                                        } label: {
                                            Label("Edit", systemImage: "pencil")
                                        }
                                        .tint(.accentCyan)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 100)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showAddTrip) {
                AddTripView()
            }
            .sheet(item: $tripToEdit) { trip in
                AddTripView(existingTrip: trip)
            }
        }
        .navigationViewStyle(.stack)
    }
}

struct FullTripCard: View {
    let trip: Trip

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(trip.routeName)
                        .font(.driveHeadline(15))
                        .foregroundColor(.textPrimary)
                    Text(trip.date, style: .date)
                        .font(.driveCaption())
                        .foregroundColor(.textMuted)
                }
                Spacer()
                StatusBadge(text: trip.trafficLevel.rawValue, color: trip.trafficLevel.color)
            }

            Divider().background(Color.bgCardAlt)

            HStack {
                TripStat(icon: "clock.fill", value: "\(trip.durationMinutes) min", color: .accentCyan)
                Spacer()
                TripStat(icon: "speedometer", value: String(format: "%.1f km", trip.distanceKm), color: .textSecondary)
                Spacer()
                TripStat(icon: "fuelpump.fill", value: "€\(String(format: "%.2f", trip.fuelCostEur))", color: .accentOrange)
                Spacer()
                HStack(spacing: 4) {
                    Text(trip.startTime, style: .time)
                    Text("→")
                    Text(trip.endTime, style: .time)
                }
                .font(.driveMonospaced(11))
                .foregroundColor(.textMuted)
            }
        }
        .padding(14)
        .cardStyle()
    }
}

struct TripStat: View {
    let icon: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 11)).foregroundColor(color)
            Text(value).font(.driveCaption(12)).foregroundColor(color)
        }
    }
}

// MARK: - Trip Detail
struct TripDetailView: View {
    @EnvironmentObject var tripsVM: TripsViewModel
    let trip: Trip

    @State private var showEdit = false
    @State private var showDeleteConfirm = false
    @Environment(\.presentationMode) var presentationMode

    var current: Trip { tripsVM.trips.first(where: { $0.id == trip.id }) ?? trip }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    // Status header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(current.routeName)
                                .font(.driveTitle(22))
                                .foregroundColor(.textPrimary)
                            Text(current.date, style: .date)
                                .font(.driveBody())
                                .foregroundColor(.textMuted)
                        }
                        Spacer()
                        StatusBadge(text: current.trafficLevel.rawValue, color: current.trafficLevel.color)
                    }
                    .padding(16)
                    .cardStyle()

                    // Stats grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        DetailStatCard(icon: "clock.fill", label: "Duration",
                                       value: "\(current.durationMinutes) min", color: .accentCyan)
                        DetailStatCard(icon: "speedometer", label: "Distance",
                                       value: String(format: "%.1f km", current.distanceKm), color: .textSecondary)
                        DetailStatCard(icon: "fuelpump.fill", label: "Fuel Cost",
                                       value: "€\(String(format: "%.2f", current.fuelCostEur))", color: .accentOrange)
                        DetailStatCard(icon: "arrow.triangle.2.circlepath", label: "Traffic",
                                       value: current.trafficLevel.rawValue, color: current.trafficLevel.color)
                    }

                    // Time
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Departed", systemImage: "figure.walk")
                                .font(.driveCaption()).foregroundColor(.textMuted)
                            Text(current.startTime, style: .time)
                                .font(.driveMonospaced(20)).foregroundColor(.accentGreen)
                        }
                        Spacer()
                        Image(systemName: "arrow.right")
                            .foregroundColor(.textMuted)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 6) {
                            Label("Arrived", systemImage: "flag.checkered")
                                .font(.driveCaption()).foregroundColor(.textMuted)
                            Text(current.endTime, style: .time)
                                .font(.driveMonospaced(20)).foregroundColor(.accentCyan)
                        }
                    }
                    .padding(16)
                    .cardStyle()

                    if !current.notes.isEmpty {
                        HStack {
                            Image(systemName: "note.text").foregroundColor(.textMuted)
                            Text(current.notes).font(.driveBody()).foregroundColor(.textSecondary)
                            Spacer()
                        }
                        .padding(14)
                        .cardStyle()
                    }

                    HStack(spacing: 12) {
                        Button {
                            showDeleteConfirm = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        Button { showEdit = true } label: {
                            Label("Edit Trip", systemImage: "pencil")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }

                    Spacer().frame(height: 100)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
        .navigationTitle("Trip Details")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showEdit) {
            AddTripView(existingTrip: current)
        }
        .alert("Delete Trip", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                tripsVM.delete(current)
                presentationMode.wrappedValue.dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This trip record will be permanently deleted.")
        }
    }
}

struct DetailStatCard: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).font(.system(size: 18)).foregroundColor(color)
            Text(value).font(.driveMonospaced()).foregroundColor(.textPrimary)
            Text(label).font(.driveCaption()).foregroundColor(.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .cardStyle()
    }
}

// MARK: - Add Trip
struct AddTripView: View {
    @EnvironmentObject var tripsVM: TripsViewModel
    @EnvironmentObject var routesVM: RoutesViewModel
    @Environment(\.presentationMode) var presentationMode

    var existingTrip: Trip? = nil

    @State private var routeName: String
    @State private var date: Date
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var distanceKm: String
    @State private var fuelCost: String
    @State private var trafficLevel: Trip.TrafficLevel
    @State private var notes: String
    @State private var showValidation = false

    init(existingTrip: Trip? = nil) {
        self.existingTrip = existingTrip
        let t = existingTrip
        _routeName = State(initialValue: t?.routeName ?? "")
        _date = State(initialValue: t?.date ?? Date())
        _startTime = State(initialValue: t?.startTime ?? Date())
        _endTime = State(initialValue: t?.endTime ?? Date().addingTimeInterval(1200))
        _distanceKm = State(initialValue: t != nil ? String(format: "%.1f", t!.distanceKm) : "")
        _fuelCost = State(initialValue: t != nil ? String(format: "%.2f", t!.fuelCostEur) : "")
        _trafficLevel = State(initialValue: t?.trafficLevel ?? .free)
        _notes = State(initialValue: t?.notes ?? "")
    }

    var durationMinutes: Int {
        max(0, Int(endTime.timeIntervalSince(startTime) / 60))
    }

    var isValid: Bool { !routeName.isEmpty }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        // Route name
                        if routesVM.routes.isEmpty {
                            DWTextField(placeholder: "Route name", text: $routeName, icon: "map.fill")
                        } else {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Route").font(.driveCaption()).foregroundColor(.textMuted)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(routesVM.routes) { route in
                                            Button {
                                                routeName = route.name
                                                distanceKm = String(format: "%.1f", route.distanceKm)
                                            } label: {
                                                Text(route.name)
                                                    .font(.driveCaption())
                                                    .foregroundColor(routeName == route.name ? .bgPrimary : .textSecondary)
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 6)
                                                    .background(routeName == route.name ? Color.accentCyan : Color.bgCard)
                                                    .cornerRadius(16)
                                            }
                                        }
                                    }
                                }
                                if routeName.isEmpty {
                                    DWTextField(placeholder: "Or type route name", text: $routeName, icon: "map.fill")
                                }
                            }
                        }

                        // Date
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Date").font(.driveCaption()).foregroundColor(.textMuted)
                            DatePicker("", selection: $date, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .labelsHidden()
                                .colorScheme(.dark)
                        }

                        // Times
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Start time").font(.driveCaption()).foregroundColor(.textMuted)
                                DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute)
                                    .datePickerStyle(.compact)
                                    .labelsHidden()
                                    .colorScheme(.dark)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 6) {
                                Text("End time").font(.driveCaption()).foregroundColor(.textMuted)
                                DatePicker("", selection: $endTime, displayedComponents: .hourAndMinute)
                                    .datePickerStyle(.compact)
                                    .labelsHidden()
                                    .colorScheme(.dark)
                            }
                        }
                        .padding(12)
                        .background(Color.bgCard)
                        .cornerRadius(12)

                        // Duration indicator
                        HStack {
                            Image(systemName: "clock.fill").foregroundColor(.accentCyan)
                            Text("Duration: \(durationMinutes) minutes")
                                .font(.driveBody())
                                .foregroundColor(.textSecondary)
                            Spacer()
                        }

                        DWTextField(placeholder: "Distance (km)", text: $distanceKm, icon: "ruler.fill", keyboard: .decimalPad)
                        DWTextField(placeholder: "Fuel cost (€)", text: $fuelCost, icon: "fuelpump.fill", keyboard: .decimalPad)

                        // Traffic level
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Traffic level").font(.driveCaption()).foregroundColor(.textMuted)
                            HStack(spacing: 8) {
                                ForEach(Trip.TrafficLevel.allCases, id: \.self) { level in
                                    Button {
                                        withAnimation { trafficLevel = level }
                                    } label: {
                                        VStack(spacing: 4) {
                                            Image(systemName: level.icon)
                                                .font(.system(size: 18))
                                                .foregroundColor(trafficLevel == level ? .bgPrimary : level.color)
                                            Text(level.rawValue)
                                                .font(.driveCaption(10))
                                                .foregroundColor(trafficLevel == level ? .bgPrimary : level.color)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(trafficLevel == level ? level.color : level.color.opacity(0.12))
                                        .cornerRadius(10)
                                    }
                                }
                            }
                        }

                        // Notes
                        DWTextField(placeholder: "Notes (optional)", text: $notes, icon: "note.text")

                        if showValidation && !isValid {
                            Text("Please enter a route name.")
                                .font(.driveCaption())
                                .foregroundColor(.accentRed)
                        }

                        Button("Save Trip") { save() }
                            .buttonStyle(PrimaryButtonStyle())
                            .padding(.top, 4)
                    }
                    .padding(20)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle(existingTrip == nil ? "New Trip" : "Edit Trip")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(leading: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            }.foregroundColor(.accentCyan))
        }
    }

    private func save() {
        showValidation = true
        guard isValid else { return }
        var trip = existingTrip ?? Trip(routeName: "", date: Date(), durationMinutes: 0,
                                       distanceKm: 0, fuelCostEur: 0, trafficLevel: .free,
                                       notes: "", startTime: Date(), endTime: Date())
        trip.routeName = routeName.trimmingCharacters(in: .whitespaces)
        trip.date = date
        trip.startTime = startTime
        trip.endTime = endTime
        trip.durationMinutes = durationMinutes
        trip.distanceKm = Double(distanceKm) ?? 0
        trip.fuelCostEur = Double(fuelCost) ?? 0
        trip.trafficLevel = trafficLevel
        trip.notes = notes

        if existingTrip != nil { tripsVM.update(trip) } else { tripsVM.add(trip) }
        presentationMode.wrappedValue.dismiss()
    }
}
