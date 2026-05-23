import SwiftUI

@main
struct DriveWatchApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var routesVM = RoutesViewModel()
    @StateObject private var tripsVM = TripsViewModel()
    @StateObject private var alertsVM = AlertsViewModel()
    @StateObject private var expensesVM = ExpensesViewModel()
    @StateObject private var notificationsVM = NotificationsViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(routesVM)
                .environmentObject(tripsVM)
                .environmentObject(alertsVM)
                .environmentObject(expensesVM)
                .environmentObject(notificationsVM)
                .preferredColorScheme(appState.theme.colorScheme)
        }
    }
}

// MARK: - Root View (manages Splash → Onboarding → Main flow)
struct RootView: View {
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @State private var showSplash = true
    @State private var splashDone = false

    var body: some View {
        ZStack {
            if showSplash {
                SplashView { onSplashComplete() }
                    .transition(.opacity)
            } else if !hasCompletedOnboarding {
                OnboardingView()
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing),
                        removal: .opacity
                    ))
            } else {
                MainTabView()
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing),
                        removal: .opacity
                    ))
            }
        }
        .animation(.easeInOut(duration: 0.4), value: showSplash)
        .animation(.easeInOut(duration: 0.4), value: hasCompletedOnboarding)
    }

    private func onSplashComplete() {
        withAnimation { showSplash = false }
    }
}

// MARK: - Main Tab View
struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var alertsVM: AlertsViewModel
    @State private var selectedTab = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                DashboardView()
                    .tag(0)
                RoutesView()
                    .tag(1)
                TripsView()
                    .tag(2)
                TrafficOverviewView()
                    .tag(3)
                HistoryView()
                    .tag(4)
                SettingsView()
                    .tag(5)
            }

            // Custom Tab Bar
            CustomTabBar(selectedTab: $selectedTab, unreadAlerts: alertsVM.unreadCount)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

// MARK: - Custom Tab Bar
struct CustomTabBar: View {
    @Binding var selectedTab: Int
    var unreadAlerts: Int

    let tabs: [(icon: String, label: String)] = [
        ("square.grid.2x2.fill", "Dashboard"),
        ("map.fill", "Routes"),
        ("car.fill", "Trips"),
        ("antenna.radiowaves.left.and.right", "Traffic"),
        ("clock.arrow.circlepath", "History"),
        ("gearshape.fill", "Settings")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs.indices, id: \.self) { i in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        selectedTab = i
                    }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            Image(systemName: tabs[i].icon)
                                .font(.system(size: 22, weight: selectedTab == i ? .semibold : .regular))
                                .foregroundColor(selectedTab == i ? .accentCyan : .textMuted)
                                .scaleEffect(selectedTab == i ? 1.1 : 1.0)

                            // Badge for traffic (index 3)
                            if i == 3 && unreadAlerts > 0 {
                                Circle()
                                    .fill(Color.accentRed)
                                    .frame(width: 8, height: 8)
                                    .offset(x: 10, y: -8)
                            }
                        }

                        Text(tabs[i].label)
                            .font(.driveCaption(10))
                            .foregroundColor(selectedTab == i ? .accentCyan : .textMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 24)
        .background(
            Color.bgCard
                .shadow(color: .black.opacity(0.4), radius: 16, x: 0, y: -4)
                .ignoresSafeArea()
        )
    }
}
