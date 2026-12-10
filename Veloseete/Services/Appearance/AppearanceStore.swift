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
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: Self.key) }
    }

    init(defaults: UserDefaults = .standard) {
        mode = defaults.string(forKey: Self.key).flatMap(AppearanceMode.init(rawValue:)) ?? .system
    }
}
