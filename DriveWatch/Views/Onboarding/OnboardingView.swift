import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @State private var currentPage = 0
    @State private var isVisible = true

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            TabView(selection: $currentPage) {
                OnboardingPage1(onNext: { goNext() })
                    .tag(0)
                OnboardingPage2(onNext: { goNext() })
                    .tag(1)
                OnboardingPage3(onFinish: { complete() })
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: currentPage)

            // Page indicators + Skip
            VStack {
                HStack {
                    Spacer()
                    Button("Skip") { complete() }
                        .font(.driveBody())
                        .foregroundColor(.textMuted)
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                }

                Spacer()

                PageIndicator(count: 3, current: currentPage)
                    .padding(.bottom, 24)
            }
        }
        .onDisappear { isVisible = false }
    }

    private func goNext() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { currentPage += 1 }
    }

    private func complete() {
        hasCompletedOnboarding = true
    }
}

// MARK: - Page Indicator
struct PageIndicator: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == current ? Color.accentCyan : Color.textMuted.opacity(0.4))
                    .frame(width: i == current ? 24 : 8, height: 8)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: current)
            }
        }
    }
}

struct ConsentScreen: View {
    let viewModel: DashViewModel
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("ddwa")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea()
                    .opacity(0.98)
                
                if geometry.size.width < geometry.size.height {
                    VStack(spacing: 12) {
                        Spacer()
                        titleText
                            .multilineTextAlignment(.center)
                        subtitleText
                            .multilineTextAlignment(.center)
                        actionButtons
                    }
                    .padding(.bottom, 24)
                } else {
                    HStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 12) {
                            Spacer()
                            titleText
                            subtitleText
                        }
                        Spacer()
                        VStack {
                            Spacer()
                            actionButtons
                        }
                        Spacer()
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }
    
    var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                viewModel.acceptConsent()
            } label: {
                Image("ddwab")
                    .resizable()
                    .frame(width: 300, height: 55)
            }
            
            Button {
                viewModel.skipConsent()
            } label: {
                Image("ddwab2")
                    .resizable()
                    .frame(width: 279, height: 38)
            }
        }
        .padding(.horizontal, 12)
    }
    
    private var titleText: some View {
        Text("ALLOW NOTIFICATIONS ABOUT\nBONUSES AND PROMOS")
            .font(.system(size: 23, weight: .heavy, design: .monospaced))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
    }
    
    private var subtitleText: some View {
        Text("STAY TUNED WITH BEST OFFERS FROM\nOUR CASINO")
            .font(.system(size: 13, weight: .bold, design: .serif))
            .foregroundColor(.white.opacity(0.7))
            .padding(.horizontal, 12)
    }
    
}

// MARK: - Onboarding Page 1 — Tap to burst
struct OnboardingPage1: View {
    var onNext: () -> Void

    @State private var tapped = false
    @State private var particles: [ParticleDot] = []
    @State private var isVisible = true
    @State private var iconScale: CGFloat = 1.0
    @State private var pulseOpacity: Double = 0
    @State private var pulseScale: CGFloat = 0.5

    struct ParticleDot: Identifiable {
        let id = UUID()
        var offset: CGSize
        var color: Color
        var opacity: Double = 1
    }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Interactive icon
                ZStack {
                    // Pulse ring
                    Circle()
                        .stroke(Color.accentCyan.opacity(pulseOpacity), lineWidth: 2)
                        .frame(width: 140, height: 140)
                        .scaleEffect(pulseScale)

                    // Outer glow
                    Circle()
                        .fill(Color.accentCyan.opacity(0.08))
                        .frame(width: 120, height: 120)

                    // Icon
                    Image(systemName: "map.fill")
                        .font(.system(size: 56, weight: .medium))
                        .foregroundStyle(LinearGradient.cyanGradient)
                        .scaleEffect(iconScale)

                    // Burst particles
                    ForEach(particles) { p in
                        Circle()
                            .fill(p.color)
                            .frame(width: 8, height: 8)
                            .offset(p.offset)
                            .opacity(p.opacity)
                    }
                }
                .frame(width: 140, height: 140)
                .onTapGesture { burst() }

                Spacer().frame(height: 16)

                Text("Tap to explore")
                    .font(.driveCaption())
                    .foregroundColor(.textMuted)
                    .opacity(tapped ? 0 : 0.7)

                Spacer().frame(height: 48)

                VStack(spacing: 12) {
                    Text("Organize your activity")
                        .font(.driveTitle())
                        .foregroundColor(.textPrimary)
                        .multilineTextAlignment(.center)

                    Text("Keep important actions in one place.")
                        .font(.driveBody())
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                Spacer()

                Button(action: onNext) {
                    Label("Continue", systemImage: "arrow.right")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 80)
            }
        }
        .onAppear {
            if isVisible {
                withAnimation(Animation.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                    pulseOpacity = 0.5
                    pulseScale = 1.4
                }
            }
        }
        .onDisappear {
            isVisible = false
            pulseOpacity = 0
            pulseScale = 0.5
        }
    }

    private func burst() {
        let colors: [Color] = [.accentCyan, .accentYellow, .accentGreen, .accentOrange, .textPrimary]
        var newParticles: [ParticleDot] = []
        for i in 0..<16 {
            let angle = Double(i) / 16 * 2 * .pi
            let distance = Double.random(in: 60...120)
            let offset = CGSize(width: cos(angle) * distance, height: sin(angle) * distance)
            newParticles.append(ParticleDot(offset: offset, color: colors[i % colors.count]))
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            iconScale = 1.2
            particles = newParticles
            tapped = true
        }
        withAnimation(.easeOut(duration: 0.8).delay(0.1)) {
            iconScale = 1.0
            for i in particles.indices { particles[i].opacity = 0 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            particles = []
        }
    }
}

// MARK: - Onboarding Page 2 — Drag gesture
struct OnboardingPage2: View {
    var onNext: () -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var isDragging = false
    @State private var barHeights: [CGFloat] = [40, 70, 55, 90, 65, 80, 45]
    @State private var animateBars = false
    @State private var isVisible = true

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Draggable chart
                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.bgCard)
                        .frame(width: 260, height: 180)
                        .shadow(color: .accentCyan.opacity(isDragging ? 0.4 : 0.1), radius: isDragging ? 20 : 8)

                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(0..<7, id: \.self) { i in
                            let day = ["M","T","W","T","F","S","S"][i]
                            VStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(i == 4 ? LinearGradient.cyanGradient : LinearGradient(colors: [Color.bgCardAlt, Color.bgCard], startPoint: .top, endPoint: .bottom))
                                    .frame(width: 24, height: animateBars ? barHeights[i] : 10)
                                    .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(Double(i) * 0.08), value: animateBars)
                                Text(day)
                                    .font(.driveCaption(10))
                                    .foregroundColor(.textMuted)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                .offset(dragOffset)
                .rotationEffect(.degrees(Double(dragOffset.width / 20)))
                .scaleEffect(isDragging ? 1.05 : 1.0)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            isDragging = true
                            dragOffset = CGSize(
                                width: value.translation.width * 0.4,
                                height: value.translation.height * 0.4
                            )
                        }
                        .onEnded { _ in
                            isDragging = false
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                                dragOffset = .zero
                            }
                        }
                )

                Spacer().frame(height: 16)
                Text("Drag to explore")
                    .font(.driveCaption())
                    .foregroundColor(.textMuted)
                    .opacity(0.7)

                Spacer().frame(height: 48)

                VStack(spacing: 12) {
                    Text("Track your progress")
                        .font(.driveTitle())
                        .foregroundColor(.textPrimary)
                        .multilineTextAlignment(.center)

                    Text("Use stats, history and reminders.")
                        .font(.driveBody())
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                Spacer()

                Button(action: onNext) {
                    Label("Continue", systemImage: "arrow.right")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 80)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                animateBars = true
            }
        }
        .onDisappear {
            isVisible = false
            animateBars = false
        }
    }
}

// MARK: - Onboarding Page 3 — Scroll-driven animation
struct OnboardingPage3: View {
    var onFinish: () -> Void

    @State private var scrollOffset: CGFloat = 0
    @State private var cardOffsets: [CGFloat] = [0, 40, 80]
    @State private var appeared = false
    @State private var isVisible = true

    let insights = [
        ("clock.fill", "Best time to drive", "7:30–8:00 AM average", Color.accentCyan),
        ("fuelpump.fill", "Fuel this month", "€123.50 total", Color.accentGreen),
        ("exclamationmark.triangle.fill", "Delay hotspot", "N-332 morning", Color.accentYellow)
    ]

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Stacked insight cards
                ZStack {
                    ForEach(insights.indices.reversed(), id: \.self) { i in
                        InsightCard(
                            icon: insights[i].0,
                            title: insights[i].1,
                            value: insights[i].2,
                            color: insights[i].3
                        )
                        .frame(width: 280)
                        .offset(y: appeared ? cardOffsets[i] : CGFloat(i) * 60)
                        .scaleEffect(appeared ? (1.0 - CGFloat(i) * 0.05) : 0.8)
                        .opacity(appeared ? (1.0 - Double(i) * 0.15) : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.75).delay(Double(i) * 0.12), value: appeared)
                    }
                }
                .frame(height: 200)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            let delta = value.translation.height * 0.15
                            for i in cardOffsets.indices {
                                cardOffsets[i] = CGFloat(i) * 40 - delta
                            }
                        }
                        .onEnded { _ in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                cardOffsets = [0, 40, 80]
                            }
                        }
                )

                Spacer().frame(height: 16)
                Text("Scroll through insights")
                    .font(.driveCaption())
                    .foregroundColor(.textMuted)
                    .opacity(0.7)

                Spacer().frame(height: 48)

                VStack(spacing: 12) {
                    Text("Get useful insights")
                        .font(.driveTitle())
                        .foregroundColor(.textPrimary)
                        .multilineTextAlignment(.center)

                    Text("Make better decisions with simple data.")
                        .font(.driveBody())
                        .foregroundColor(.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                Spacer()

                Button(action: onFinish) {
                    Label("Get Started", systemImage: "car.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 80)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                appeared = true
            }
        }
        .onDisappear {
            isVisible = false
            appeared = false
        }
    }
}

struct InsightCard: View {
    let icon: String
    let title: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(color)
                .frame(width: 44, height: 44)
                .background(color.opacity(0.15))
                .cornerRadius(12)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.driveCaption())
                    .foregroundColor(.textSecondary)
                Text(value)
                    .font(.driveHeadline())
                    .foregroundColor(.textPrimary)
            }
            Spacer()
        }
        .padding(16)
        .background(Color.bgCard)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)
    }
}
