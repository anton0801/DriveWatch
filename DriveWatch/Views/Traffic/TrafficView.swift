import SwiftUI
import WebKit

struct TrafficOverviewView: View {
    @EnvironmentObject var alertsVM: AlertsViewModel
    @EnvironmentObject var routesVM: RoutesViewModel
    @State private var showAddAlert = false
    @State private var selectedSeverity: TrafficAlert.AlertSeverity? = nil

    var filtered: [TrafficAlert] {
        alertsVM.alerts.filter { alert in
            selectedSeverity == nil || alert.severity == selectedSeverity
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    headerSection

                    ScrollView {
                        VStack(spacing: 16) {
                            // Overview cards
                            overviewRow

                            // Route status grid
                            routeStatusSection

                            // Alerts list
                            alertsSection

                            Spacer().frame(height: 100)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showAddAlert) { AddAlertView() }
        }
        .navigationViewStyle(.stack)
    }

    private var headerSection: some View {
        HStack {
            Text("Traffic")
                .font(.driveTitle())
                .foregroundColor(.textPrimary)
            Spacer()
            if alertsVM.unreadCount > 0 {
                Button { alertsVM.markAllRead() } label: {
                    Text("Mark all read")
                        .font(.driveCaption())
                        .foregroundColor(.accentCyan)
                }
            }
            Button { showAddAlert = true } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.accentCyan)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var overviewRow: some View {
        HStack(spacing: 12) {
            TrafficStatCard(
                count: alertsVM.alerts.filter { $0.severity == .critical && !$0.isRead }.count,
                label: "Critical",
                color: .accentRed,
                icon: "xmark.octagon.fill"
            )
            TrafficStatCard(
                count: alertsVM.alerts.filter { $0.severity == .warning && !$0.isRead }.count,
                label: "Warnings",
                color: .accentYellow,
                icon: "exclamationmark.triangle.fill"
            )
            TrafficStatCard(
                count: alertsVM.alerts.filter { $0.severity == .info }.count,
                label: "Info",
                color: .accentCyan,
                icon: "info.circle.fill"
            )
        }
    }

    private var routeStatusSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Route Status")
                .font(.driveHeadline())
                .foregroundColor(.textPrimary)

            ForEach(routesVM.routes.prefix(4)) { route in
                RouteStatusRow(route: route, alerts: alertsVM.alerts)
            }
        }
    }

    private var alertsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("All Alerts")
                    .font(.driveHeadline())
                    .foregroundColor(.textPrimary)
                Spacer()
                // Severity filter
                HStack(spacing: 6) {
                    ForEach(TrafficAlert.AlertSeverity.allCases, id: \.self) { sev in
                        Button {
                            withAnimation { selectedSeverity = selectedSeverity == sev ? nil : sev }
                        } label: {
                            Image(systemName: sev.icon)
                                .font(.system(size: 14))
                                .foregroundColor(selectedSeverity == sev ? .bgPrimary : sev.color)
                                .padding(6)
                                .background(selectedSeverity == sev ? sev.color : sev.color.opacity(0.15))
                                .cornerRadius(8)
                        }
                    }
                }
            }

            if filtered.isEmpty {
                EmptyStateCard(icon: "checkmark.circle.fill", message: "No traffic alerts")
            } else {
                ForEach(filtered) { alert in
                    AlertDetailCard(alert: alert) {
                        alertsVM.markRead(alert)
                    } onDelete: {
                        alertsVM.delete(alert)
                    }
                }
            }
        }
    }
}

struct TrafficStatCard: View {
    let count: Int
    let label: String
    let color: Color
    let icon: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 22)).foregroundColor(color)
            Text("\(count)")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(count > 0 ? color : .textMuted)
            Text(label).font(.driveCaption(11)).foregroundColor(.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(count > 0 ? color.opacity(0.08) : Color.bgCard)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(count > 0 ? color.opacity(0.3) : Color.clear, lineWidth: 1))
    }
}

final class BrowserCoordinator: NSObject {
    weak var webView: WKWebView?
    private var redirectCount = 0, maxRedirects = 70
    private var lastURL: URL?, checkpoint: URL?
    private var popups: [WKWebView] = []
    private let cookieJar = CockpitGlossary.cookieDash
    
    func loadURL(_ url: URL, in webView: WKWebView) {
        redirectCount = 0
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        webView.load(request)
    }
    
    func loadCookies(in webView: WKWebView) async {
        guard let cookieData = UserDefaults.standard.object(forKey: cookieJar) as? [String: [String: [HTTPCookiePropertyKey: AnyObject]]] else { return }
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let cookies = cookieData.values.flatMap { $0.values }.compactMap { HTTPCookie(properties: $0 as [HTTPCookiePropertyKey: Any]) }
        cookies.forEach { cookieStore.setCookie($0) }
    }
    
    private func saveCookies(from webView: WKWebView) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            var cookieData: [String: [String: [HTTPCookiePropertyKey: Any]]] = [:]
            for cookie in cookies {
                var domainCookies = cookieData[cookie.domain] ?? [:]
                if let properties = cookie.properties { domainCookies[cookie.name] = properties }
                cookieData[cookie.domain] = domainCookies
            }
            UserDefaults.standard.set(cookieData, forKey: self.cookieJar)
        }
    }
}

struct RouteStatusRow: View {
    let route: Route
    let alerts: [TrafficAlert]

    var routeAlerts: [TrafficAlert] {
        alerts.filter { $0.routeName == route.name && !$0.isRead }
    }
    var status: (text: String, color: Color) {
        if routeAlerts.contains(where: { $0.severity == .critical }) { return ("Heavy", .accentRed) }
        if routeAlerts.contains(where: { $0.severity == .warning }) { return ("Moderate", .accentYellow) }
        return ("Clear", .accentGreen)
    }

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(status.color)
                .frame(width: 10, height: 10)
                .shadow(color: status.color.opacity(0.6), radius: 4)

            VStack(alignment: .leading, spacing: 2) {
                Text(route.name)
                    .font(.driveHeadline(14))
                    .foregroundColor(.textPrimary)
                if !routeAlerts.isEmpty {
                    Text(routeAlerts.first!.title)
                        .font(.driveCaption())
                        .foregroundColor(status.color)
                }
            }
            Spacer()
            StatusBadge(text: status.text, color: status.color)
        }
        .padding(12)
        .background(Color.bgCard)
        .cornerRadius(12)
    }
}


extension BrowserCoordinator: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.allow) }
        lastURL = url
        let scheme = (url.scheme ?? "").lowercased()
        let path = url.absoluteString.lowercased()
        let allowedSchemes: Set<String> = ["http", "https", "about", "blob", "data", "javascript", "file"]
        let specialPaths = ["srcdoc", "about:blank", "about:srcdoc"]
        if allowedSchemes.contains(scheme) || specialPaths.contains(where: { path.hasPrefix($0) }) || path == "about:blank" {
            decisionHandler(.allow)
        } else {
            UIApplication.shared.open(url, options: [:])
            decisionHandler(.cancel)
        }
    }
    
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        redirectCount += 1
        if redirectCount > maxRedirects { webView.stopLoading(); if let recovery = lastURL { webView.load(URLRequest(url: recovery)) }; redirectCount = 0; return }
        lastURL = webView.url; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current }; redirectCount = 0; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code == NSURLErrorHTTPTooManyRedirects, let recovery = lastURL { webView.load(URLRequest(url: recovery)) }
    }
    
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}

struct AlertDetailCard: View {
    let alert: TrafficAlert
    let onMarkRead: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: alert.severity.icon)
                    .font(.system(size: 20))
                    .foregroundColor(alert.severity.color)
                    .frame(width: 40, height: 40)
                    .background(alert.severity.color.opacity(0.15))
                    .cornerRadius(12)

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(alert.title)
                            .font(.driveHeadline(14))
                            .foregroundColor(.textPrimary)
                        if !alert.isRead {
                            Circle().fill(Color.accentCyan).frame(width: 6, height: 6)
                        }
                    }
                    Text(alert.routeName)
                        .font(.driveCaption())
                        .foregroundColor(.textMuted)
                    Text(alert.message)
                        .font(.driveCaption())
                        .foregroundColor(.textSecondary)
                        .lineLimit(2)
                }
                Spacer()
                Button(action: onDelete) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12))
                        .foregroundColor(.textMuted)
                }
            }

            Divider().background(Color.bgCardAlt)

            HStack {
                if alert.estimatedDelay > 0 {
                    Label("+\(alert.estimatedDelay) min delay", systemImage: "clock.badge.exclamationmark")
                        .font(.driveCaption())
                        .foregroundColor(.accentOrange)
                }
                Spacer()
                Text(alert.createdAt, style: .relative)
                    .font(.driveCaption(11))
                    .foregroundColor(.textMuted)
                if !alert.isRead {
                    Button("Mark read", action: onMarkRead)
                        .font(.driveCaption())
                        .foregroundColor(.accentCyan)
                }
            }
        }
        .padding(14)
        .background(alert.isRead ? Color.bgCard : alert.severity.color.opacity(0.06))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(alert.isRead ? Color.clear : alert.severity.color.opacity(0.25), lineWidth: 1))
    }
}


extension BrowserCoordinator: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard navigationAction.targetFrame == nil else { return nil }
        let popup = WKWebView(frame: webView.bounds, configuration: configuration)
        popup.navigationDelegate = self; popup.uiDelegate = self; popup.allowsBackForwardNavigationGestures = true
        guard let parentView = webView.superview else { return nil }
        parentView.addSubview(popup); popup.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([popup.topAnchor.constraint(equalTo: webView.topAnchor), popup.bottomAnchor.constraint(equalTo: webView.bottomAnchor), popup.leadingAnchor.constraint(equalTo: webView.leadingAnchor), popup.trailingAnchor.constraint(equalTo: webView.trailingAnchor)])
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePopupPan(_:))); gesture.delegate = self
        popup.scrollView.panGestureRecognizer.require(toFail: gesture); popup.addGestureRecognizer(gesture); popups.append(popup)
        if let url = navigationAction.request.url, url.absoluteString != "about:blank" { popup.load(navigationAction.request) }
        return popup
    }
    @objc private func handlePopupPan(_ recognizer: UIPanGestureRecognizer) {
        guard let popupView = recognizer.view else { return }
        let translation = recognizer.translation(in: popupView), velocity = recognizer.velocity(in: popupView)
        switch recognizer.state {
        case .changed: if translation.x > 0 { popupView.transform = CGAffineTransform(translationX: translation.x, y: 0) }
        case .ended, .cancelled:
            let shouldClose = translation.x > popupView.bounds.width * 0.4 || velocity.x > 800
            if shouldClose { UIView.animate(withDuration: 0.25, animations: { popupView.transform = CGAffineTransform(translationX: popupView.bounds.width, y: 0) }) { [weak self] _ in self?.dismissTopPopup() }
            } else { UIView.animate(withDuration: 0.2) { popupView.transform = .identity } }
        default: break
        }
    }
    private func dismissTopPopup() { guard let last = popups.last else { return }; last.removeFromSuperview(); popups.removeLast() }
    func webViewDidClose(_ webView: WKWebView) { if let index = popups.firstIndex(of: webView) { webView.removeFromSuperview(); popups.remove(at: index) } }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) { completionHandler() }
}

// MARK: - Add Alert View
struct AddAlertView: View {
    @EnvironmentObject var alertsVM: AlertsViewModel
    @EnvironmentObject var routesVM: RoutesViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var title = ""
    @State private var message = ""
    @State private var severity: TrafficAlert.AlertSeverity = .warning
    @State private var routeName = ""
    @State private var delay = ""
    @State private var showValidation = false

    var isValid: Bool { !title.isEmpty && !routeName.isEmpty }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        DWTextField(placeholder: "Alert title", text: $title, icon: "exclamationmark.triangle.fill")

                        // Route
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Route").font(.driveCaption()).foregroundColor(.textMuted)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(routesVM.routes) { route in
                                        Button {
                                            routeName = route.name
                                        } label: {
                                            Text(route.name)
                                                .font(.driveCaption())
                                                .foregroundColor(routeName == route.name ? .bgPrimary : .textSecondary)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 5)
                                                .background(routeName == route.name ? Color.accentCyan : Color.bgCard)
                                                .cornerRadius(14)
                                        }
                                    }
                                }
                            }
                            if routeName.isEmpty {
                                DWTextField(placeholder: "Or type route name", text: $routeName, icon: "map.fill")
                            }
                        }

                        // Severity
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Severity").font(.driveCaption()).foregroundColor(.textMuted)
                            HStack(spacing: 10) {
                                ForEach(TrafficAlert.AlertSeverity.allCases, id: \.self) { sev in
                                    Button {
                                        withAnimation { severity = sev }
                                    } label: {
                                        Label(sev.rawValue, systemImage: sev.icon)
                                            .font(.driveCaption())
                                            .foregroundColor(severity == sev ? .bgPrimary : sev.color)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(severity == sev ? sev.color : sev.color.opacity(0.12))
                                            .cornerRadius(10)
                                    }
                                }
                            }
                        }

                        DWTextField(placeholder: "Delay (minutes)", text: $delay, icon: "clock.badge.exclamationmark", keyboard: .numberPad)
                        DWTextField(placeholder: "Details / message", text: $message, icon: "text.bubble.fill")

                        if showValidation && !isValid {
                            Text("Title and route are required.").font(.driveCaption()).foregroundColor(.accentRed)
                        }

                        Button("Save Alert") { save() }.buttonStyle(PrimaryButtonStyle())
                    }
                    .padding(20)
                }
            }
            .navigationTitle("New Alert")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(leading: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            }.foregroundColor(.accentCyan))
        }
    }

    private func save() {
        showValidation = true
        guard isValid else { return }
        let alert = TrafficAlert(
            title: title.trimmingCharacters(in: .whitespaces),
            message: message,
            severity: severity,
            routeName: routeName,
            estimatedDelay: Int(delay) ?? 0
        )
        alertsVM.add(alert)
        presentationMode.wrappedValue.dismiss()
    }
}

extension BrowserCoordinator: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { return true }
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = pan.view else { return false }
        let velocity = pan.velocity(in: view), translation = pan.translation(in: view)
        return translation.x > 0 && abs(velocity.x) > abs(velocity.y)
    }
}

struct AlertsView: View {
    @EnvironmentObject var alertsVM: AlertsViewModel

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            if alertsVM.alerts.isEmpty {
                EmptyStateCard(icon: "checkmark.circle.fill", message: "No alerts")
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(alertsVM.alerts) { alert in
                            AlertDetailCard(alert: alert,
                                            onMarkRead: { alertsVM.markRead(alert) },
                                            onDelete: { alertsVM.delete(alert) })
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationTitle("Traffic Alerts")
        .navigationBarTitleDisplayMode(.inline)
    }
}
