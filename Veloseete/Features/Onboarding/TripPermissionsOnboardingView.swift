import SwiftUI

private enum OnboardingPage: Int, CaseIterable {
    case drives
    case insights
    case auto
    case permissions
}

struct TripPermissionsOnboardingView: View {
    @EnvironmentObject private var permissions: TripPermissionsManager
    @EnvironmentObject private var permissionsStore: TripPermissionsStore
    @ObservedObject private var recorder = TripRecordingService.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var onComplete: (() -> Void)?

    @State private var page: OnboardingPage
    @State private var routeProgress: CGFloat = 0
    @State private var routeArrival = false
    @State private var insightProgress: Double = 0
    @State private var insightArrival = false
    /// The user asked for Auto-start but Always location isn't granted yet.
    @State private var wantsAuto = false
    @State private var autoDemoOn = false

    init(startAtPermissions: Bool = false, onComplete: (() -> Void)? = nil) {
        self.onComplete = onComplete
        _page = State(initialValue: startAtPermissions ? .permissions : .drives)
    }

    var body: some View {
        ZStack {
            VeloseeteBackground()
            ambientGlow

            VStack(spacing: 0) {
                topBar

                Group {
                    switch page {
                    case .drives:
                        valuePage(
                            eyebrow: "DRIVES, LOGGED",
                            title: "Every drive,\nlogged for you.",
                            subtitle: "Veloseete records your trips in the background, so your car’s history builds itself.",
                            visual: AnyView(routeVisual)
                        )
                    case .insights:
                        valuePage(
                            eyebrow: "FUEL & SERVICE",
                            title: "Know your car,\nnot just the km.",
                            subtitle: "Fuel range, running costs and your next service, worked out from your drives and fill-ups.",
                            visual: AnyView(insightVisual)
                        )
                    case .auto:
                        autoPage
                    case .permissions:
                        permissionsPage
                    }
                }
                .id(page)
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))

                bottomBar
            }
        }
        .onAppear {
            permissions.refreshStatuses()
            animateCurrentPage()
        }
        .onChange(of: page) { _, _ in animateCurrentPage() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { permissions.refreshStatuses() }
        }
        .onChange(of: permissions.locationStatus) { _, status in
            guard wantsAuto else { return }
            if status == .always {
                recorder.setAutoTracking(true)
                wantsAuto = false
            } else if status == .whenInUse {
                permissions.requestAlwaysLocation()
            }
        }
    }

    private var ambientGlow: some View {
        Circle()
            .fill(VS.Color.accent.opacity(0.10))
            .frame(width: 330, height: 330)
            .blur(radius: 90)
            .offset(x: 170, y: page == .permissions ? 250 : -170)
            .animation(.easeInOut(duration: 0.7), value: page)
            .allowsHitTesting(false)
    }

    private var topBar: some View {
        HStack(spacing: VS.Spacing.row) {
            Image("VeloseeteMark")
                .resizable()
                .scaledToFit()
                .frame(width: 30, height: 30)
                .accessibilityHidden(true)

            Spacer()

            HStack(spacing: VS.Spacing.tight) {
                ForEach(OnboardingPage.allCases, id: \.rawValue) { item in
                    Capsule()
                        .fill(item == page ? VS.Color.accent : Color.vsInk(0.16))
                        .frame(width: item == page ? 24 : 7, height: 7)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.82), value: page)

            if page != .permissions {
                Button("Skip") { goToPermissions() }
                    .font(VS.TextStyle.footnote(.semibold))
                    .foregroundStyle(VS.Color.textSecondary)
                    .frame(width: 44, alignment: .trailing)
            } else {
                Color.clear.frame(width: 44, height: 1)
            }
        }
        .padding(.horizontal, VS.Spacing.card)
        .padding(.top, VS.Spacing.row)
        .padding(.bottom, VS.Spacing.xs)
    }

    private func valuePage(
        eyebrow: String,
        title: String,
        subtitle: String,
        visual: AnyView
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 8)
            visual
                .frame(maxWidth: .infinity)
                .frame(height: 315)

            Spacer(minLength: 16)

            Text(eyebrow)
                .font(VS.TextStyle.caption2(.bold))
                .tracking(1.5)
                .foregroundStyle(VS.Color.accentInk)

            Text(title)
                .font(VS.TextStyle.displaySmall())
                .tracking(-1.2)
                .foregroundStyle(VS.Color.textPrimary)
                .padding(.top, VS.Spacing.snug)

            Text(subtitle)
                .font(VS.TextStyle.body())
                .foregroundStyle(VS.Color.textSecondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, VS.Spacing.sm)
        }
        .padding(.horizontal, VS.Spacing.lg)
        .padding(.bottom, VS.Spacing.snug)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: VS.Radius.device, style: .continuous)
            .fill(Color.vsInk(0.035))
            .overlay {
                RoundedRectangle(cornerRadius: VS.Radius.device, style: .continuous)
                    .stroke(VS.Color.divider, lineWidth: 1)
            }
    }

    /// A tiny map: faint streets, a glowing route, start and finish, and the row it becomes in My Drives.
    private var routeVisual: some View {
        ZStack {
            cardBackground

            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                let mapH = h * 0.62

                ZStack {
                    // Streets
                    Path { path in
                        for i in 1..<5 {
                            let y = mapH * CGFloat(i) / 5
                            path.move(to: CGPoint(x: 24, y: y))
                            path.addLine(to: CGPoint(x: w - 24, y: y + CGFloat(i % 2 == 0 ? 10 : -8)))
                        }
                        for i in 1..<6 {
                            let x = (w - 48) * CGFloat(i) / 6 + 24
                            path.move(to: CGPoint(x: x, y: 26))
                            path.addLine(to: CGPoint(x: x + CGFloat(i % 2 == 0 ? 14 : -10), y: mapH - 6))
                        }
                    }
                    .stroke(Color.vsInk(0.07), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

                    // Route
                    let route = Path { path in
                        path.move(to: CGPoint(x: w * 0.16, y: mapH * 0.84))
                        path.addCurve(
                            to: CGPoint(x: w * 0.82, y: mapH * 0.2),
                            control1: CGPoint(x: w * 0.42, y: mapH * 0.9),
                            control2: CGPoint(x: w * 0.4, y: mapH * 0.2)
                        )
                    }
                    route
                        .trim(from: 0, to: routeProgress)
                        .stroke(VS.Color.accent.opacity(0.28), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .blur(radius: 6)
                    route
                        .trim(from: 0, to: routeProgress)
                        .stroke(VS.Color.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))

                    Circle()
                        .fill(Color.white)
                        .frame(width: 16, height: 16)
                        .overlay(Circle().stroke(VS.Color.accent, lineWidth: 4))
                        .position(x: w * 0.16, y: mapH * 0.84)
                    Image(systemName: "flag.fill")
                        .font(VS.TextStyle.Symbol.control(.bold))
                        .foregroundStyle(VS.Color.navPill)
                        .frame(width: 38, height: 38)
                        .background(VS.Color.accent, in: Circle())
                        .shadow(color: VS.Color.accent.opacity(0.35), radius: 12)
                        .scaleEffect(routeArrival ? 1 : 0.6)
                        .opacity(routeArrival ? 1 : 0)
                        .position(x: w * 0.82, y: mapH * 0.2)

                    // The drive row it becomes
                    HStack(spacing: VS.Spacing.sm) {
                        VSIcon(icon: .car, size: 20, weight: .fill, tint: VS.Color.accentInk)
                            .frame(width: 44, height: 44)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Afternoon drive")
                                .font(VS.TextStyle.subheadline(.semibold))
                                .foregroundStyle(VS.Color.textPrimary)
                            Text("Logged automatically")
                                .font(VS.TextStyle.caption2())
                                .foregroundStyle(VS.Color.textTertiary)
                        }
                        Spacer(minLength: 6)
                        VStack(alignment: .trailing, spacing: 3) {
                            Text("8.1 km")
                                .font(VS.TextStyle.subheadline(.semibold))
                                .foregroundStyle(VS.Color.accentInk)
                            Text("18 min")
                                .font(VS.TextStyle.caption2())
                                .foregroundStyle(VS.Color.textTertiary)
                        }
                    }
                    .padding(VS.Spacing.row)
                    .glassCard()
                    .padding(.horizontal, VS.Spacing.relaxed)
                    .position(x: w / 2, y: h - 50)
                    .offset(y: routeArrival ? 0 : 14)
                    .opacity(routeArrival ? 1 : 0)
                }
            }
        }
    }

    /// Mirrors the Fuels and Service tabs: a tank gauge with range, and the next service.
    private var insightVisual: some View {
        ZStack {
            cardBackground

            VStack(spacing: VS.Spacing.sm) {
                HStack(spacing: VS.Spacing.md) {
                    ZStack {
                        Circle()
                            .stroke(Color.vsInk(0.10), lineWidth: 11)
                        Circle()
                            .trim(from: 0, to: 0.62 * insightProgress)
                            .stroke(VS.Color.accent, style: StrokeStyle(lineWidth: 11, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .shadow(color: VS.Color.accent.opacity(0.35), radius: 8)
                        VStack(spacing: 0) {
                            Text("\(Int(62 * insightProgress))%")
                                .font(VS.TextStyle.title())
                                .foregroundStyle(VS.Color.textPrimary)
                            Text("TANK")
                                .font(VS.TextStyle.caption2(.bold))
                                .tracking(1)
                                .foregroundStyle(VS.Color.textTertiary)
                        }
                    }
                    .frame(width: 112, height: 112)

                    VStack(alignment: .leading, spacing: VS.Spacing.sm) {
                        insightStat(value: "\(Int(410 * insightProgress)) km", label: "RANGE LEFT")
                        insightStat(value: String(format: "%.1f", 7.4 * insightProgress), label: "L / 100 KM")
                    }
                    Spacer(minLength: 0)
                }
                .padding(VS.Spacing.relaxed)
                .glassCard(elevated: true)

                HStack(spacing: VS.Spacing.sm) {
                    VSIcon(icon: .wrench, size: 20, weight: .regular, tint: VS.Color.accentInk)
                        .frame(width: 44, height: 44)
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Oil change in 2,781 km")
                            .font(VS.TextStyle.subheadline(.semibold))
                            .foregroundStyle(VS.Color.textPrimary)
                        Capsule()
                            .fill(Color.vsInk(0.10))
                            .frame(height: 6)
                            .overlay(alignment: .leading) {
                                GeometryReader { bar in
                                    Capsule()
                                        .fill(VS.Color.accent)
                                        .frame(width: bar.size.width * 0.42 * insightProgress)
                                }
                            }
                    }
                }
                .padding(VS.Spacing.row)
                .glassCard()
                .offset(y: insightArrival ? 0 : 16)
                .opacity(insightArrival ? 1 : 0)
            }
            .padding(VS.Spacing.roomy)
        }
    }

    private func insightStat(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(VS.TextStyle.headline(.semibold))
                .foregroundStyle(VS.Color.textPrimary)
            Text(label)
                .font(VS.TextStyle.caption2(.bold))
                .tracking(0.8)
                .foregroundStyle(VS.Color.textTertiary)
        }
    }

    private func animateCurrentPage() {
        if reduceMotion {
            routeProgress = 1
            routeArrival = true
            insightProgress = 1
            insightArrival = true
            return
        }

        switch page {
        case .drives:
            routeProgress = 0
            routeArrival = false
            withAnimation(.easeInOut(duration: 1.05)) { routeProgress = 1 }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.68).delay(0.72)) {
                routeArrival = true
            }
        case .insights:
            insightProgress = 0
            insightArrival = false
            withAnimation(.easeOut(duration: 0.9)) { insightProgress = 1 }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.78).delay(0.35)) {
                insightArrival = true
            }
        case .auto:
            autoDemoOn = false
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75).delay(0.5)) { autoDemoOn = true }
        case .permissions:
            break
        }
    }

    // MARK: Auto-start

    private var autoControlState: PermissionControlState {
        if recorder.autoTrackingEnabled && permissions.locationStatus == .always { return .on }
        if wantsAuto || recorder.autoTrackingEnabled { return permissions.locationStatus.needsSettings ? .settings : .partial }
        return permissions.locationStatus.needsSettings && wantsAuto ? .settings : .off
    }

    private var autoDetail: String {
        switch autoControlState {
        case .on: return "Records every drive for you"
        case .partial: return "Choose “Always” so it works in the background"
        case .settings: return "Open Settings and set Location to Always"
        case .off: return "Start and stop drives on its own"
        }
    }

    private func handleAutoAction() {
        if autoControlState == .on {
            recorder.setAutoTracking(false)
            wantsAuto = false
            return
        }
        wantsAuto = true
        switch permissions.locationStatus {
        case .always:
            recorder.setAutoTracking(true)
            wantsAuto = false
        case .notDetermined: permissions.requestWhenInUseLocation()
        case .whenInUse: permissions.requestAlwaysLocation()
        case .denied, .restricted: permissions.openSettings()
        }
    }

    private var autoRow: some View {
        permissionRow(
            icon: .car,
            title: "Auto-start drives",
            detail: autoDetail,
            state: autoControlState,
            action: handleAutoAction
        )
    }

    /// Explains Auto-start: the switch on the Drives card, and what it does.
    private var autoPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 8)
            ZStack {
                cardBackground
                VStack(spacing: VS.Spacing.md) {
                    HStack(spacing: VS.Spacing.snug) {
                        Image(systemName: "bolt.badge.automatic.fill")
                            .font(VS.TextStyle.Symbol.control(.bold))
                            .foregroundStyle(autoDemoOn ? VS.Color.accentInk : VS.Color.textTertiary)
                        Text("Auto-start")
                            .font(VS.TextStyle.subheadline(.bold))
                            .foregroundStyle(VS.Color.textPrimary)
                        ZStack(alignment: autoDemoOn ? .trailing : .leading) {
                            Capsule().fill(autoDemoOn ? VS.Color.accent : Color.vsInk(0.16))
                            Circle().fill(Color.white).frame(width: 20, height: 20).padding(2)
                                .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                        }
                        .frame(width: 48, height: 26)
                    }
                    .padding(.horizontal, VS.Spacing.md)
                    .padding(.vertical, 11)
                    .background(Capsule().fill(VS.Color.bgPrimary.opacity(0.7)))
                    .overlay(Capsule().strokeBorder(autoDemoOn ? VS.Color.accent.opacity(0.6) : Color.vsInk(0.16), lineWidth: 1.5))

                    Image(systemName: "arrow.down")
                        .font(VS.TextStyle.Symbol.body(.bold))
                        .foregroundStyle(VS.Color.textTertiary)

                    HStack(spacing: VS.Spacing.sm) {
                        VSIcon(icon: .car, size: 20, weight: .fill, tint: VS.Color.accentInk)
                            .frame(width: 44, height: 44)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Drive recorded")
                                .font(VS.TextStyle.subheadline(.semibold))
                                .foregroundStyle(VS.Color.textPrimary)
                            Text("Started and stopped by itself")
                                .font(VS.TextStyle.caption2())
                                .foregroundStyle(VS.Color.textTertiary)
                        }
                        Spacer(minLength: 6)
                        Text("12.4 km")
                            .font(VS.TextStyle.subheadline(.semibold))
                            .foregroundStyle(VS.Color.accentInk)
                    }
                    .padding(VS.Spacing.row)
                    .glassCard()
                    .padding(.horizontal, VS.Spacing.relaxed)
                }
            }
            .frame(height: 250)

            Spacer(minLength: 14)

            Text("AUTO-START")
                .font(VS.TextStyle.caption2(.bold))
                .tracking(1.5)
                .foregroundStyle(VS.Color.accentInk)
            Text("Hands-free,\nevery drive.")
                .font(VS.TextStyle.displaySmall())
                .tracking(-1.2)
                .foregroundStyle(VS.Color.textPrimary)
                .padding(.top, VS.Spacing.snug)
            Text("Turn on Auto-start and Veloseete records a drive the moment you set off and saves it when you stop. Find the switch on the Drives card any time. It needs Location set to Always.")
                .font(VS.TextStyle.body())
                .foregroundStyle(VS.Color.textSecondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, VS.Spacing.sm)

            autoRow
                .glassCard(elevated: true)
                .padding(.top, VS.Spacing.md)
        }
        .padding(.horizontal, VS.Spacing.lg)
        .padding(.bottom, VS.Spacing.snug)
    }

    private var permissionsPage: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: VS.Spacing.md) {
                permissionsVisual
                    .frame(height: 84)

                VStack(alignment: .leading, spacing: VS.Spacing.snug) {
                    Text("ALLOW ACCESS")
                        .font(VS.TextStyle.caption2(.bold))
                        .tracking(1.5)
                        .foregroundStyle(VS.Color.accentInk)
                    Text("Switch on what\nmakes it work.")
                        .font(VS.TextStyle.displaySmall())
                        .tracking(-1.2)
                        .foregroundStyle(VS.Color.textPrimary)
                    Text("Each permission has one clear job, and you can change any of them in Settings.")
                        .font(VS.TextStyle.body())
                        .foregroundStyle(VS.Color.textSecondary)
                        .lineSpacing(4)
                }

                VStack(spacing: 0) {
                    permissionRow(
                        icon: .mapPin,
                        title: "Location",
                        detail: locationDetail,
                        state: locationControlState,
                        action: handleLocationAction
                    )
                    divider
                    permissionRow(
                        icon: .personSimpleRun,
                        title: "Motion",
                        detail: "Tells a drive from a walk",
                        state: motionControlState,
                        action: handleMotionAction
                    )
                    divider
                    permissionRow(
                        icon: .bell,
                        title: "Notifications",
                        detail: "Asks you to confirm a trip",
                        state: notificationControlState,
                        action: handleNotificationAction
                    )
                    divider
                    autoRow
                }
                .glassCard(elevated: true)

                HStack(spacing: VS.Spacing.xs) {
                    VSIcon(icon: .eye, size: 16, weight: .regular, tint: VS.Color.textTertiary)
                    Text("No ads. We never sell your movement.")
                        .font(VS.TextStyle.caption2())
                        .foregroundStyle(VS.Color.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, VS.Spacing.xxs)
            }
            .padding(.horizontal, VS.Spacing.card)
            .padding(.top, VS.Spacing.snug)
            .padding(.bottom, VS.Spacing.roomy)
        }
    }

    /// Three small jobs, one clear promise.
    private var permissionsVisual: some View {
        ZStack {
            cardBackground
            HStack(spacing: 0) {
                ForEach(Array([VSIconName.mapPin, .personSimpleRun, .bell].enumerated()), id: \.offset) { index, icon in
                    VSIcon(icon: icon, size: 24, weight: .fill, tint: VS.Color.accentInk)
                                    .frame(width: 50, height: 50)
                    if index < 2 {
                        Capsule()
                            .fill(VS.Color.accent.opacity(0.35))
                            .frame(height: 2)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, VS.Spacing.xs)
                    }
                }
            }
            .padding(.horizontal, VS.Spacing.module)
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(VS.Color.divider)
            .frame(height: 1)
            .padding(.leading, 62)
    }

    private enum PermissionControlState {
        case off
        case partial
        case on
        case settings
    }

    private func permissionRow(
        icon: VSIconName,
        title: String,
        detail: String,
        state: PermissionControlState,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: VS.Spacing.row) {
                permissionTile(icon: icon, state: state)

                VStack(alignment: .leading, spacing: VS.Spacing.xxs) {
                    Text(title)
                        .font(VS.TextStyle.headline(.semibold))
                        .foregroundStyle(VS.Color.textPrimary)
                    Text(detail)
                        .font(VS.TextStyle.caption2())
                        .foregroundStyle(state == .settings ? VS.Color.warningInk : VS.Color.textTertiary)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)
                permissionSwitch(state)
            }
            .padding(.horizontal, VS.Spacing.row)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(accessibilityValue(for: state))
    }

    /// Plain icon, no box: filled and dark when granted, quiet when not, amber when it needs attention.
    private func permissionTile(icon: VSIconName, state: PermissionControlState) -> some View {
        let isOn = state == .on
        let needsAttention = state == .settings || state == .partial
        return VSIcon(
            icon: icon,
            size: 24,
            weight: isOn ? .fill : .regular,
            tint: isOn ? VS.Color.accentInk : (needsAttention ? VS.Color.warning : VS.Color.textSecondary)
        )
        .frame(width: 34, height: 44)
    }

    /// Modern switch: soft white knob that glides, a check when fully on, a centred
    /// knob when only half-allowed, and an arrow when iOS Settings has to be opened.
    private func permissionSwitch(_ state: PermissionControlState) -> some View {
        let trackWidth: CGFloat = 56
        let knob: CGFloat = 26
        let inset: CGFloat = 3
        let travel = trackWidth - knob - inset * 2
        let offset: CGFloat = {
            switch state {
            case .on: return travel
            case .partial: return travel / 2
            case .off, .settings: return 0
            }
        }()
        let track: Color = {
            switch state {
            case .on: return VS.Color.accent
            case .partial: return VS.Color.warning
            case .off, .settings: return Color.vsInk(0.14)
            }
        }()

        return ZStack(alignment: .leading) {
            Capsule()
                .fill(track)
                .overlay(Capsule().stroke(Color.vsInk(state == .off || state == .settings ? 0.06 : 0), lineWidth: 1))
            Circle()
                .fill(VS.Color.navPill)
                .frame(width: knob, height: knob)
                .shadow(color: .black.opacity(0.25), radius: 3, y: 1.5)
                .overlay {
                    switch state {
                    case .on:
                        Image(systemName: "checkmark")
                            .font(VS.TextStyle.Symbol.small(.heavy))
                            .foregroundStyle(Color.white)
                    case .partial:
                        Image(systemName: "location.fill")
                            .font(VS.TextStyle.Symbol.mini(.bold))
                            .foregroundStyle(Color.white)
                    case .settings:
                        Image(systemName: "arrow.up.right")
                            .font(VS.TextStyle.Symbol.mini(.bold))
                            .foregroundStyle(Color.white)
                    case .off:
                        EmptyView()
                    }
                }
                .offset(x: inset + offset)
        }
        .frame(width: trackWidth, height: 32)
        .animation(.spring(response: 0.32, dampingFraction: 0.74), value: String(describing: state))
    }

    private var bottomBar: some View {
        VStack(spacing: VS.Spacing.snug) {
            PrimaryCTAButton(
                title: page == .permissions
                    ? TrackyVoice.Soft.permissionsStartExploring
                    : TrackyVoice.Soft.permissionsKeepGoing,
                icon: page == .permissions ? .checkCircle : nil
            ) {
                if page == .permissions { complete() } else { advance() }
            }

            if page == .permissions {
                Button(TrackyVoice.Soft.permissionsLater) { complete() }
                    .font(VS.TextStyle.footnote(.semibold))
                    .foregroundStyle(VS.Color.textSecondary)
            }
        }
        .padding(.horizontal, VS.Spacing.card)
        .padding(.top, VS.Spacing.sm)
        .padding(.bottom, VS.Spacing.relaxed)
        .background(
            LinearGradient(
                colors: [.clear, VS.Color.bgPrimary.opacity(0.96), VS.Color.bgPrimary],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
        )
    }

    private var locationDetail: String {
        switch permissions.locationStatus {
        case .whenInUse: return "Tap again to allow background trips"
        case .always: return "Records your route and distance"
        case .denied, .restricted: return "Open Settings to allow access"
        case .notDetermined: return "Records your route and distance"
        }
    }

    private var locationControlState: PermissionControlState {
        switch permissions.locationStatus {
        case .notDetermined: return .off
        case .whenInUse: return .partial
        case .always: return .on
        case .denied, .restricted: return .settings
        }
    }

    private var motionControlState: PermissionControlState {
        switch permissions.motionStatus {
        case .authorized, .unavailable: return .on
        case .notDetermined: return .off
        case .denied, .restricted: return .settings
        }
    }

    private var notificationControlState: PermissionControlState {
        switch permissions.notificationStatus {
        case .authorized, .provisional, .ephemeral: return .on
        case .notDetermined: return .off
        case .denied: return .settings
        }
    }

    private func accessibilityValue(for state: PermissionControlState) -> String {
        switch state {
        case .off: return "Off"
        case .partial: return "While using enabled; background access available"
        case .on: return "On"
        case .settings: return "Needs Settings"
        }
    }

    private func handleLocationAction() {
        switch permissions.locationStatus {
        case .notDetermined: permissions.requestWhenInUseLocation()
        case .whenInUse: permissions.requestAlwaysLocation()
        case .always: break
        case .denied, .restricted: permissions.openSettings()
        }
    }

    private func handleMotionAction() {
        switch permissions.motionStatus {
        case .notDetermined: permissions.requestMotion()
        case .denied, .restricted: permissions.openSettings()
        case .authorized, .unavailable: break
        }
    }

    private func handleNotificationAction() {
        switch permissions.notificationStatus {
        case .notDetermined: permissions.requestNotifications()
        case .denied: permissions.openSettings()
        case .authorized, .provisional, .ephemeral: break
        }
    }

    private func advance() {
        guard let next = OnboardingPage(rawValue: page.rawValue + 1) else { return }
        withAnimation(.spring(response: 0.42, dampingFraction: 0.88)) { page = next }
    }

    private func goToPermissions() {
        withAnimation(.spring(response: 0.42, dampingFraction: 0.88)) { page = .permissions }
    }

    private func complete() {
        permissionsStore.complete()
        onComplete?()
    }
}
