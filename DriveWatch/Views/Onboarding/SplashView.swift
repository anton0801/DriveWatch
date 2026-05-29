import SwiftUI
import Combine
import Network

struct SplashView: View {

    // Phase control
    @State private var isVisible = true
    @State private var phase: Int = 0

    // Background gradient shift
    @State private var gradientOffset: CGFloat = 0

    // Road animation
    @State private var roadLineOffset: CGFloat = 0
    @State private var roadOpacity: Double = 0
    @State private var networkMonitor = NWPathMonitor()
    @State private var carX: CGFloat = -200

    // Logo entrance
    @State private var logoScale: CGFloat = 0.3
    @State private var logoOpacity: Double = 0
    @State private var titleOffset: CGFloat = 30
    @State private var cancellables = Set<AnyCancellable>()
    @State private var subtitleOpacity: Double = 0

    // Exit
    @State private var exitScale: CGFloat = 1.0
    @State private var exitOpacity: Double = 1.0
    @StateObject private var viewModel = DashViewModel()

    // Particle dots
    @State private var particleOpacity: Double = 0
    @State private var particleOffset: CGFloat = 0

    var body: some View {
        NavigationView {
            ZStack {
                backgroundLayer
                
                GeometryReader { geo in
                    Image("ll_wv")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .ignoresSafeArea()
                        .opacity(0.2)
                        .blur(radius: 8)
                }
                .ignoresSafeArea()
                
                NavigationLink(
                    destination: DashViewer().navigationBarHidden(true),
                    isActive: $viewModel.navigateToWeb
                ) { EmptyView() }
                
                NavigationLink(
                    destination: RootView().navigationBarBackButtonHidden(true),
                    isActive: $viewModel.navigateToMain
                ) { EmptyView() }

                if isVisible {
                    roadLayer
                    particleLayer
                }

                logoLayer
            }
            .background(Color.bgPrimary)
            .ignoresSafeArea()
            .scaleEffect(exitScale)
            .opacity(exitOpacity)
            .fullScreenCover(isPresented: $viewModel.showPermissionPrompt) {
                ConsentScreen(viewModel: viewModel)
            }
            .fullScreenCover(isPresented: $viewModel.showOfflineView) {
                OfflineScreen()
            }
            .onAppear { runAnimation() }
            .onDisappear {
                isVisible = false
                stopAllAnimations()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - Background
    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "#0F172A"),
                    Color(hex: "#0D1B2A").opacity(0.9 + gradientOffset * 0.1),
                    Color(hex: "#111827")
                ],
                startPoint: .init(x: 0.2 + gradientOffset * 0.3, y: 0),
                endPoint: .init(x: 0.8 - gradientOffset * 0.3, y: 1)
            )
            .ignoresSafeArea()
            .animation(
                isVisible ? Animation.easeInOut(duration: 2.0).repeatForever(autoreverses: true) : .default,
                value: gradientOffset
            )

            // Subtle grid
            GeometryReader { geo in
                Path { path in
                    let spacing: CGFloat = 40
                    var x: CGFloat = 0
                    while x < geo.size.width {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: geo.size.height))
                        x += spacing
                    }
                }
                .stroke(Color.accentCyan.opacity(0.04), lineWidth: 0.5)

                Path { path in
                    let spacing: CGFloat = 40
                    var y: CGFloat = 0
                    while y < geo.size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: geo.size.width, y: y))
                        y += spacing
                    }
                }
                .stroke(Color.accentCyan.opacity(0.04), lineWidth: 0.5)
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - Road Layer
    private var roadLayer: some View {
        GeometryReader { geo in
            ZStack {
                // Road surface
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(hex: "#1E293B"))
                    .frame(width: geo.size.width, height: 80)
                    .position(x: geo.size.width / 2, y: geo.size.height * 0.65)
                    .opacity(roadOpacity)

                // Dashed center line
                DashedRoadLine(offset: roadLineOffset)
                    .frame(width: geo.size.width, height: 4)
                    .position(x: geo.size.width / 2, y: geo.size.height * 0.65)
                    .opacity(roadOpacity)

                // Moving car icon
                Image(systemName: "car.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.accentCyan)
                    .shadow(color: .accentCyan.opacity(0.8), radius: 8)
                    .position(x: carX, y: geo.size.height * 0.65)
                    .opacity(roadOpacity)

                // Speed lines behind car
                ForEach(0..<3, id: \.self) { i in
                    Capsule()
                        .fill(Color.accentCyan.opacity(0.3 - Double(i) * 0.08))
                        .frame(width: CGFloat(30 - i * 8), height: 2)
                        .position(x: carX - CGFloat(20 + i * 12), y: geo.size.height * 0.65 + CGFloat(i * 3 - 3))
                        .opacity(roadOpacity)
                }
            }
        }
    }

    // MARK: - Particle Layer
    private var particleLayer: some View {
        GeometryReader { geo in
            ForEach(0..<12, id: \.self) { i in
                Circle()
                    .fill(Color.accentCyan.opacity(0.3 + Double(i % 3) * 0.1))
                    .frame(width: CGFloat(2 + (i % 4)))
                    .position(
                        x: CGFloat(i) / 12 * geo.size.width + particleOffset * (i % 2 == 0 ? 1 : -1) * 15,
                        y: CGFloat(i % 3) * 80 + 100 + particleOffset * 10
                    )
                    .opacity(particleOpacity)
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Logo Layer
    private var logoLayer: some View {
        VStack(spacing: 0) {
            Spacer()

            // Icon
            ZStack {
                Circle()
                    .fill(Color.accentCyan.opacity(0.1))
                    .frame(width: 100, height: 100)
                Circle()
                    .stroke(Color.accentCyan.opacity(0.3), lineWidth: 1)
                    .frame(width: 100, height: 100)
                Image(systemName: "road.lanes")
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(LinearGradient.cyanGradient)
            }
            .scaleEffect(logoScale)
            .opacity(logoOpacity)

            Spacer().frame(height: 20)

            // App name
            Text("Drive Watch")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(LinearGradient(
                    colors: [.textPrimary, Color.accentCyan.opacity(0.8)],
                    startPoint: .leading, endPoint: .trailing
                ))
                .opacity(logoOpacity)
                .offset(y: titleOffset)

            Spacer().frame(height: 8)

            // Subtitle
            Text("Loading app...")
                .font(.driveBody())
                .foregroundColor(.textMuted)
                .tracking(2)
                .opacity(subtitleOpacity)

            Spacer()
            Spacer()
        }
    }

    // MARK: - Animation Sequence
    private func runAnimation() {
        setupStreams()
        setupNetworkMonitoring()
        viewModel.boot()
        // Phase 1 (0–0.6s): Background builds in + particles appear
        withAnimation(.easeIn(duration: 0.6)) {
            gradientOffset = 1
            particleOpacity = 0.6
        }
        if isVisible {
            withAnimation(Animation.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                particleOffset = 1
            }
        }

        // Phase 2 (0.6–1.4s): Road + car appear
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            guard self.isVisible else { return }
            withAnimation(.easeIn(duration: 0.5)) {
                self.roadOpacity = 1
            }
            if self.isVisible {
                withAnimation(Animation.linear(duration: 1.2).repeatForever(autoreverses: true)) {
                    self.carX = 500
                }
                withAnimation(Animation.linear(duration: 0.6).repeatForever(autoreverses: false)) {
                    self.roadLineOffset = 1
                }
            }
        }

        // Phase 3 (1.4–2.2s): Logo entrance with spring
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
            guard self.isVisible else { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) {
                self.logoScale = 1.0
                self.logoOpacity = 1.0
                self.titleOffset = 0
            }
            withAnimation(.easeIn(duration: 0.4).delay(0.25)) {
                self.subtitleOpacity = 1.0
            }
        }
        
        func setupStreams() {
            NotificationCenter.default.publisher(for: .attributionArrived)
                .compactMap { $0.userInfo?["conversionData"] as? [String: Any] }
                .sink { data in
                    viewModel.ingestAttribution(data)
                }
                .store(in: &cancellables)
            
            NotificationCenter.default.publisher(for: .deeplinksArrived)
                .compactMap { $0.userInfo?["deeplinksData"] as? [String: Any] }
                .sink { data in
                    viewModel.ingestDeeplinks(data)
                }
                .store(in: &cancellables)
        }
        
        func setupNetworkMonitoring() {
            networkMonitor.pathUpdateHandler = { path in
                Task { @MainActor in
                    viewModel.networkConnectivityChanged(path.status == .satisfied)
                }
            }
            networkMonitor.start(queue: .global(qos: .background))
        }
        
    }

    private func stopAllAnimations() {
        gradientOffset = 0
        roadLineOffset = 0
        roadOpacity = 0
        carX = -200
        logoScale = 0.3
        logoOpacity = 0
        titleOffset = 30
        subtitleOpacity = 0
        particleOpacity = 0
        particleOffset = 0
        exitScale = 1.0
        exitOpacity = 1.0
    }
}

struct DashedRoadLine: View {
    var offset: CGFloat

    var body: some View {
        GeometryReader { geo in
            let dashWidth: CGFloat = 30
            let gapWidth: CGFloat = 20
            let total = dashWidth + gapWidth
            let count = Int(geo.size.width / total) + 2

            HStack(spacing: gapWidth) {
                ForEach(0..<count, id: \.self) { _ in
                    Capsule()
                        .fill(Color.accentYellow.opacity(0.7))
                        .frame(width: dashWidth, height: 4)
                }
            }
            .offset(x: -total + offset * total)
            .animation(
                offset > 0 ? Animation.linear(duration: 0.6).repeatForever(autoreverses: false) : .default,
                value: offset
            )
        }
    }
}
