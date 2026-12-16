import SwiftUI

/// Light / Dark / follow the phone. Stored on the device, applied at the app root.
enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

final class AppearanceStore: ObservableObject {
    static let shared = AppearanceStore()
    private static let key = "veloseete.appearance"

    @Published var mode: AppearanceMode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: Self.key)
            Self.applyToPresentedScreens(mode)
        }
    }

    /// SwiftUI's `preferredColorScheme` inside an already-open sheet can keep the old scheme when the
    /// change is made from that same sheet. Set the UIKit override on the windows and on every
    /// presented sheet so an open drawer follows the new choice straight away.
    private static func applyToPresentedScreens(_ mode: AppearanceMode) {
        let style: UIUserInterfaceStyle = switch mode {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
        DispatchQueue.main.async {
            for scene in UIApplication.shared.connectedScenes {
                guard let windowScene = scene as? UIWindowScene else { continue }
                for window in windowScene.windows {
                    window.overrideUserInterfaceStyle = style
                    var controller = window.rootViewController
                    while let presented = controller?.presentedViewController {
                        presented.overrideUserInterfaceStyle = style
                        controller = presented
                    }
                }
            }
        }
    }

    init(defaults: UserDefaults = .standard) {
        mode = defaults.string(forKey: Self.key).flatMap(AppearanceMode.init(rawValue:)) ?? .system
    }
}
