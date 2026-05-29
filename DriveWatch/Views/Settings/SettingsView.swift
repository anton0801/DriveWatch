import SwiftUI
import WebKit
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var notificationsVM: NotificationsViewModel
    @EnvironmentObject var tripsVM: TripsViewModel
    @EnvironmentObject var routesVM: RoutesViewModel
    @EnvironmentObject var expensesVM: ExpensesViewModel
    @EnvironmentObject var alertsVM: AlertsViewModel

    @State private var showClearConfirm = false
    @State private var showExportConfirm = false
    @State private var showNotificationsDenied = false
    @State private var notificationsPermissionGranted = false
    @State private var showReports = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                List {
                    // MARK: Appearance
                    Section {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("App Theme")
                                .font(.driveCaption())
                                .foregroundColor(.textMuted)

                            HStack(spacing: 8) {
                                ForEach(AppTheme.allCases, id: \.self) { theme in
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            appState.theme = theme
                                        }
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: themeIcon(theme))
                                                .font(.system(size: 13))
                                            Text(theme.rawValue)
                                                .font(.driveCaption())
                                        }
                                        .foregroundColor(appState.theme == theme ? .bgPrimary : .textSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(appState.theme == theme ? Color.accentCyan : Color.bgCard)
                                        .cornerRadius(10)
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 4)
                        .listRowBackground(Color.bgCard)
                    } header: {
                        Text("Appearance")
                            .font(.driveCaption())
                            .foregroundColor(.textMuted)
                    }

                    // MARK: Units
                    Section {
                        SettingsPicker(
                            title: "Distance Unit",
                            icon: "ruler",
                            selection: $appState.distanceUnit,
                            options: ["km", "mi"]
                        )
                        SettingsPicker(
                            title: "Currency",
                            icon: "eurosign.circle",
                            selection: $appState.currency,
                            options: ["EUR", "USD", "GBP"]
                        )
                        SettingsPicker(
                            title: "Language",
                            icon: "globe",
                            selection: $appState.language,
                            options: ["English", "Español", "Deutsch"]
                        )
                    } header: {
                        Text("Units & Region")
                            .font(.driveCaption())
                            .foregroundColor(.textMuted)
                    }

                    // MARK: Notifications
                    Section {
                        // Main toggle
                        HStack {
                            Image(systemName: "bell.fill")
                                .foregroundColor(.accentCyan)
                                .frame(width: 28)
                            Text("Notifications")
                                .font(.driveBody())
                                .foregroundColor(.textPrimary)
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { notificationsVM.setting.isEnabled },
                                set: { newVal in
                                    notificationsVM.setting.isEnabled = newVal
                                    if newVal {
                                        requestNotificationsPermission()
                                    } else {
                                        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
                                    }
                                }
                            ))
                            .tint(.accentCyan)
                        }
                        .listRowBackground(Color.bgCard)

                        if notificationsVM.setting.isEnabled {
                            // Notification time
                            HStack {
                                Image(systemName: "clock.fill")
                                    .foregroundColor(.accentCyan)
                                    .frame(width: 28)
                                DatePicker("Alert time",
                                           selection: $notificationsVM.setting.time,
                                           displayedComponents: .hourAndMinute)
                                    .font(.driveBody())
                                    .foregroundColor(.textPrimary)
                                    .colorScheme(.dark)
                                    .onChange(of: notificationsVM.setting.time) { _ in
                                        notificationsVM.scheduleNotifications()
                                    }
                            }
                            .listRowBackground(Color.bgCard)

                            // Frequency
                            SettingsPicker(
                                title: "Frequency",
                                icon: "calendar.badge.clock",
                                selection: Binding(
                                    get: { notificationsVM.setting.frequency.rawValue },
                                    set: { val in
                                        if let f = NotificationSetting.NotificationFrequency(rawValue: val) {
                                            notificationsVM.setting.frequency = f
                                            notificationsVM.scheduleNotifications()
                                        }
                                    }
                                ),
                                options: NotificationSetting.NotificationFrequency.allCases.map(\.rawValue)
                            )

                            // Types
                            ForEach(NotificationSetting.NotificationType.allCases, id: \.self) { type in
                                HStack {
                                    Image(systemName: type.icon)
                                        .foregroundColor(.accentCyan)
                                        .frame(width: 28)
                                    Text(type.rawValue)
                                        .font(.driveBody())
                                        .foregroundColor(.textPrimary)
                                    Spacer()
                                    Toggle("", isOn: Binding(
                                        get: { notificationsVM.setting.types.contains(type) },
                                        set: { isOn in
                                            if isOn { notificationsVM.setting.types.append(type) }
                                            else { notificationsVM.setting.types.removeAll { $0 == type } }
                                            notificationsVM.scheduleNotifications()
                                        }
                                    ))
                                    .tint(.accentCyan)
                                }
                                .listRowBackground(Color.bgCard)
                            }
                        }
                    } header: {
                        Text("Notifications")
                            .font(.driveCaption())
                            .foregroundColor(.textMuted)
                    }

                    // MARK: Data
                    Section {
                        Button {
                            showReports = true
                        } label: {
                            SettingsRow(icon: "chart.bar.fill", title: "View Reports", color: .accentGreen)
                        }
                        .listRowBackground(Color.bgCard)

                        Button {
                            exportData()
                        } label: {
                            SettingsRow(icon: "square.and.arrow.up", title: "Export Data", color: .accentCyan)
                        }
                        .listRowBackground(Color.bgCard)

                        Button {
                            showClearConfirm = true
                        } label: {
                            SettingsRow(icon: "trash.fill", title: "Clear All Data", color: .accentRed)
                        }
                        .listRowBackground(Color.bgCard)
                    } header: {
                        Text("Data & Privacy")
                            .font(.driveCaption())
                            .foregroundColor(.textMuted)
                    }

                    // MARK: About
                    Section {
                        SettingsInfoRow(label: "Version", value: "1.0.0")
                        SettingsInfoRow(label: "Build", value: "100")
                        SettingsInfoRow(label: "Routes saved", value: "\(routesVM.routes.count)")
                        SettingsInfoRow(label: "Trips logged", value: "\(tripsVM.trips.count)")
                        SettingsInfoRow(label: "Expenses", value: "€\(String(format: "%.2f", expensesVM.totalThisMonth)) this month")
                    } header: {
                        Text("About")
                            .font(.driveCaption())
                            .foregroundColor(.textMuted)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Color.bgPrimary)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .onAppear { checkNotificationsPermission() }
            .alert("Clear all data?", isPresented: $showClearConfirm) {
                Button("Clear Everything", role: .destructive) { clearAllData() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("All trips, routes, and expenses will be permanently deleted. This cannot be undone.")
            }
            .alert("Export Ready", isPresented: $showExportConfirm) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("In a production app, your data would be exported as a CSV or JSON file.")
            }
            .alert("Notifications Blocked", isPresented: $showNotificationsDenied) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) {
                    notificationsVM.setting.isEnabled = false
                }
            } message: {
                Text("Please enable notifications for Drive Watch in iOS Settings.")
            }
            .sheet(isPresented: $showReports) {
                ReportsView()
            }
        }
        .navigationViewStyle(.stack)
    }

    private func themeIcon(_ theme: AppTheme) -> String {
        switch theme {
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        case .system: return "iphone"
        }
    }

    private func requestNotificationsPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                if granted {
                    notificationsPermissionGranted = true
                    notificationsVM.scheduleNotifications()
                } else {
                    notificationsVM.setting.isEnabled = false
                    showNotificationsDenied = true
                }
            }
        }
    }

    private func checkNotificationsPermission() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                notificationsPermissionGranted = settings.authorizationStatus == .authorized
            }
        }
    }

    private func exportData() {
        // Create CSV string of trips data
        var csv = "Route,Date,Duration(min),Distance(km),Fuel(EUR),Traffic\n"
        for trip in tripsVM.trips {
            let formatter = DateFormatter()
            formatter.dateStyle = .short
            csv += "\(trip.routeName),\(formatter.string(from: trip.date)),\(trip.durationMinutes),\(trip.distanceKm),\(trip.fuelCostEur),\(trip.trafficLevel.rawValue)\n"
        }
        // In production this would write to a temp file and open share sheet
        UserDefaults.standard.set(csv, forKey: "dw_export_csv")
        showExportConfirm = true
    }

    private func clearAllData() {
        tripsVM.trips = []
        routesVM.routes = []
        expensesVM.expenses = []
        alertsVM.alerts = []
        // Persist empty arrays
        PersistenceHelper.save([Trip](), key: "dw_trips")
        PersistenceHelper.save([Route](), key: "dw_routes")
        PersistenceHelper.save([ExpenseNote](), key: "dw_expenses")
        PersistenceHelper.save([TrafficAlert](), key: "dw_alerts")
    }
}



// MARK: - Settings Components
struct SettingsRow: View {
    let icon: String
    let title: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 28)
            Text(title)
                .font(.driveBody())
                .foregroundColor(.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundColor(.textMuted)
        }
        .padding(.vertical, 2)
    }
}

struct SettingsPicker: View {
    let title: String
    let icon: String
    @Binding var selection: String
    let options: [String]

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.accentCyan)
                .frame(width: 28)
            Picker(title, selection: $selection) {
                ForEach(options, id: \.self) { option in
                    Text(option).tag(option)
                }
            }
            .pickerStyle(.menu)
            .tint(.accentCyan)
            .font(.driveBody())
        }
        .listRowBackground(Color.bgCard)
    }
}

struct BrowserContainer: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> BrowserCoordinator { BrowserCoordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let webView = buildWebView(coordinator: context.coordinator)
        context.coordinator.webView = webView
        context.coordinator.loadURL(url, in: webView)
        Task { await context.coordinator.loadCookies(in: webView) }
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    private func buildWebView(coordinator: BrowserCoordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = WKProcessPool()
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.preferences = preferences
        let contentController = WKUserContentController()
        let script = WKUserScript(
            source: """
            (function() {
                const meta = document.createElement('meta');
                meta.name = 'viewport';
                meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
                document.head.appendChild(meta);
                const style = document.createElement('style');
                style.textContent = `body{touch-action:pan-x pan-y;-webkit-user-select:none;}input,textarea{font-size:16px!important;}`;
                document.head.appendChild(style);
                document.addEventListener('gesturestart', e => e.preventDefault());
                document.addEventListener('gesturechange', e => e.preventDefault());
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        contentController.addUserScript(script)
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let pagePreferences = WKWebpagePreferences()
        pagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = pagePreferences
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.minimumZoomScale = 1.0
        webView.scrollView.maximumZoomScale = 1.0
        webView.scrollView.bounces = false
        webView.scrollView.bouncesZoom = false
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        return webView
    }
}

struct SettingsInfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.driveBody())
                .foregroundColor(.textSecondary)
            Spacer()
            Text(value)
                .font(.driveBody())
                .foregroundColor(.textMuted)
        }
        .listRowBackground(Color.bgCard)
    }
}
