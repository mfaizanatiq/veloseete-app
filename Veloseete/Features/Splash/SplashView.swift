import SwiftUI

/// How much of the splash a launch gets.
enum SplashMode: Equatable {
    /// First launch on this install or version — the whole animation.
    case full
    /// Every other cold launch — sped up, and gone as soon as the app is ready.
    case quick
    /// Opened from a notification, Live Activity or widget — straight to the app.
    case skip

    var duration: Double { self == .full ? 1.22 : 0.78 }
}

/// Decides the splash for this launch and remembers which version saw the full one.
@MainActor
final class SplashCoordinator: ObservableObject {
    static let shared = SplashCoordinator()

    private static let lastFullVersionKey = "veloseete.splash.lastFullVersion.hop"

    @Published private(set) var mode: SplashMode
    @Published private(set) var isShowing = true
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard, bundle: Bundle = .main) {
        self.defaults = defaults
        let current = Self.versionString(bundle: bundle)
        mode = Self.mode(lastFullVersion: defaults.string(forKey: Self.lastFullVersionKey), currentVersion: current)
        if mode == .full {
            // Saved up front: killing the app mid-animation shouldn't replay it forever.
            defaults.set(current, forKey: Self.lastFullVersionKey)
        }
    }

    static func mode(lastFullVersion: String?, currentVersion: String) -> SplashMode {
        lastFullVersion == currentVersion ? .quick : .full
    }

    /// "1.4 (37)" — a new TestFlight build counts as an update too.
    static func versionString(bundle: Bundle) -> String {
        let short = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        return "\(short) (\(build))"
    }

    /// The launch came from something the person tapped — get out of the way.
    func skip() {
        guard isShowing else { return }
        mode = .skip
        finish()
    }

    func finish() {
        guard isShowing else { return }
        withAnimation(.easeOut(duration: mode == .skip ? 0.15 : 0.3)) {
            isShowing = false
        }
    }
}

struct SplashView: View {
    let mode: SplashMode
    /// Auth resolved and data on screen underneath — quick mode can leave.
    let isAppReady: Bool
    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    // Positions are fractions of the mascot width. Compression keeps the
    // lower edge planted, then the body stretches along the takeoff arc.
    private struct Pose {
        var x: CGFloat = 0
        var y: CGFloat = 0
        var height: CGFloat = 1
        var tilt: Double = 0
        var shadow: CGFloat = 1
        var gaze: CGFloat = 0
        var eyelid: CGFloat = 1

        static let ready = Pose(x: -0.13, tilt: -6)
        static let crouch = Pose(x: -0.14, y: 0.085, height: 0.83, tilt: -10, gaze: -0.055)
        static let launch = Pose(x: -0.08, y: -0.21, height: 1.15, tilt: 3, shadow: 0.72, gaze: -0.045)
        static let apex = Pose(x: 0.04, y: -0.39, height: 1.02, tilt: 13, shadow: 0.48)
        static let fall = Pose(x: 0.085, y: -0.07, height: 1.08, tilt: 5, shadow: 0.87, gaze: 0.035)
        static let land = Pose(x: 0.075, y: 0.09, height: 0.82, tilt: -3, shadow: 1.12, eyelid: 0.08)
        static let rebound = Pose(x: 0.02, y: -0.075, height: 1.05, tilt: -5, shadow: 0.85)
    }

    @State private var pose = Pose.ready
    @State private var minimumElapsed = false

    var body: some View {
        GeometryReader { proxy in
            let size = min(260, min(proxy.size.width, proxy.size.height) * 0.46)
            let frame = reduceMotion ? Pose() : pose
            ZStack {
                VeloseeteBackground()
                Ellipse()
                    .fill(.black.opacity(0.32))
                    .frame(width: size * 0.58, height: size * 0.06)
                    .blur(radius: size * 0.035)
                    .scaleEffect(frame.shadow)
                    .opacity(Double(frame.shadow))
                    .offset(x: size * frame.x, y: size * 0.62)
                TrackySquircle(size: size, eyelid: frame.eyelid, gaze: frame.gaze)
                    .scaleEffect(x: 1 / frame.height, y: frame.height)
                    .rotationEffect(.degrees(frame.tilt))
                    .offset(x: size * frame.x, y: size * frame.y)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { onFinished() }
        .accessibilityHidden(true)
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            let duration = mode.duration
            do {
                // Allow the first frame to appear before moving the mascot.
                try await Task.sleep(for: .milliseconds(65))
                if !reduceMotion {
                    @MainActor func move(_ target: Pose, _ fraction: Double, _ curve: Animation) async throws {
                        try Task.checkCancellation()
                        withAnimation(curve) { pose = target }
                        try await Task.sleep(for: .seconds(duration * fraction))
                    }
                    try await move(.crouch, 0.16, .easeInOut(duration: duration * 0.16))
                    try await move(.launch, 0.09, .easeIn(duration: duration * 0.09))
                    try await move(.apex, 0.20, .easeOut(duration: duration * 0.20))
                    try await move(.fall, 0.18, .easeIn(duration: duration * 0.18))
                    try await move(.land, 0.075, .easeOut(duration: duration * 0.075))
                    try await move(.rebound, 0.115, .easeOut(duration: duration * 0.115))
                    try await move(Pose(), 0.18, .spring(duration: duration * 0.18, bounce: 0.22))
                } else {
                    try await Task.sleep(for: .milliseconds(300))
                }
                minimumElapsed = true
                if mode == .full {
                    onFinished()
                } else {
                    // Bound the wait if authentication stalls.
                    try await Task.sleep(for: .seconds(3 - duration))
                    onFinished()
                }
            } catch { return } // Dismissed by a tap or deep link.
        }
        .onChange(of: mode == .quick && isAppReady && minimumElapsed) { _, ready in
            if ready { onFinished() }
        }
    }
}

private struct TrackySquircle: View {
    let size: CGFloat
    let eyelid: CGFloat
    let gaze: CGFloat

    var body: some View {
        ZStack {
            let shape = RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
            shape.fill(RadialGradient(
                colors: [Color(hex: 0xFBFBAB), Color(hex: 0xEBF37C),
                         Color(hex: 0xCFDF54), Color(hex: 0xB6C53E)],
                center: UnitPoint(x: 0.35, y: 0.29), startRadius: 0, endRadius: size * 0.74
            ))
            shape.fill(LinearGradient(colors: [.white.opacity(0.88), .clear],
                                         startPoint: .topLeading, endPoint: UnitPoint(x: 0.28, y: 0.32)))
            ForEach([-1, 1], id: \.self) { side in
                Circle().fill(RadialGradient(colors: [Color(hex: 0xB1BC24).opacity(0.55), .clear],
                                             center: .center, startRadius: 0, endRadius: size * 0.09))
                    .frame(width: size * 0.18)
                    .offset(x: CGFloat(side) * size * 0.29, y: size * 0.048)
            }
            if let grain = Self.grain {
                Image(decorative: grain, scale: 1)
                    .resizable().interpolation(.none).opacity(0.065).clipShape(shape)
            }
            Path { path in
                path.move(to: CGPoint(x: size * 0.344, y: size * 0.588))
                path.addQuadCurve(to: CGPoint(x: size * 0.658, y: size * 0.58),
                                  control: CGPoint(x: size * 0.5, y: size * 0.7))
            }
            .stroke(style: StrokeStyle(lineWidth: size / 24, lineCap: .round))

            HStack(spacing: size * 0.25) {
                TrackyEye()
                TrackyEye().scaleEffect(x: -1, y: 1)
            }
            .frame(width: size * 0.48, height: size * 0.09)
            .scaleEffect(x: 1, y: eyelid)
            .offset(y: size * (gaze - 0.054))
        }
        .foregroundStyle(Color(hex: 0x242220))
        .frame(width: size, height: size)
    }

    // A single monochrome texture keeps the grain stationary as Tracky moves.
    private static let grain: CGImage? = {
        let width = 256
        var seed: UInt32 = 42
        let pixels = Data((0..<(width * width)).map { _ -> UInt8 in
            seed = 1664525 &* seed &+ 1013904223
            return UInt8(seed >> 24)
        })
        guard let provider = CGDataProvider(data: pixels as CFData) else { return nil }
        return CGImage(width: width, height: width, bitsPerComponent: 8, bitsPerPixel: 8,
                       bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                       bitmapInfo: [], provider: provider, decode: nil,
                       shouldInterpolate: false, intent: .defaultIntent)
    }()
}

private struct TrackyEye: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        return Path { p in
            p.move(to: CGPoint(x: 0, y: h * 0.33))
            p.addQuadCurve(to: CGPoint(x: w * 0.1, y: h * 0.2), control: CGPoint(x: 0, y: h * 0.22))
            p.addLine(to: CGPoint(x: w * 0.85, y: 0))
            p.addQuadCurve(to: CGPoint(x: w, y: h * 0.33), control: CGPoint(x: w, y: 0))
            p.addCurve(to: CGPoint(x: 0, y: h * 0.33),
                       control1: CGPoint(x: w, y: h * 1.22), control2: CGPoint(x: 0, y: h * 1.22))
            p.closeSubpath()
        }
    }
}
