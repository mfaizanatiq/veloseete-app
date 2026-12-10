import SwiftUI
import FirebaseCore
import GoogleSignIn
import UIKit
import UserNotifications

final class VeloseeteAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        GIDSignIn.sharedInstance.handle(url)
    }

    /// Tapping a fuel/service/drive reminder lands straight in the app — no splash.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        Task { @MainActor in SplashCoordinator.shared.skip() }
        completionHandler()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}

@main
struct VeloseeteApp: App {
    @UIApplicationDelegateAdaptor(VeloseeteAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var authService: AuthService
    @StateObject private var dataStore = DataStore.shared
    @StateObject private var tripPermissions = TripPermissionsManager()
    @StateObject private var tripPermissionsStore = TripPermissionsStore.shared
    @StateObject private var profileAvatarStore = ProfileAvatarStore.shared
    @StateObject private var appearance = AppearanceStore.shared
    @StateObject private var vehiclePhotoStore = VehiclePhotoStore.shared
    private let tripRecorder = TripRecordingService.shared
    @StateObject private var splash = SplashCoordinator.shared

    init() {
        FirebaseBootstrap.configure()
        _authService = StateObject(wrappedValue: AuthService.shared)
        Self.configureChrome()
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            Group {
            if ProcessInfo.processInfo.arguments.contains("-DriveHUDPreview") {
                ActiveDriveHUDPreview()
                    .preferredColorScheme(.dark)
                    .tint(VS.Color.accent)
            } else if ProcessInfo.processInfo.arguments.contains("-TripsHeroPreview")
                || ProcessInfo.processInfo.arguments.contains("-TripsHeroPreviewDrives")
            {
                TripsHeroPreview()
                    .preferredColorScheme(.dark)
                    .tint(VS.Color.accent)
            } else if ProcessInfo.processInfo.arguments.contains("-ShotGarage")
                || ProcessInfo.processInfo.arguments.contains("-ShotFuels")
                || ProcessInfo.processInfo.arguments.contains("-ShotDriver")
                || ProcessInfo.processInfo.arguments.contains("-ShotService")
                || ProcessInfo.processInfo.arguments.contains("-ShotFuelsEarly")
                || ProcessInfo.processInfo.arguments.contains("-ShotTrips")
                || ProcessInfo.processInfo.arguments.contains("-ShotSheet")
                || ProcessInfo.processInfo.arguments.contains("-ProductShotsPreview")
            {
                ProductShotsPreview()
            } else if ProcessInfo.processInfo.arguments.contains("-TripReviewPreview") {
                TripReviewPreview()
            } else if ProcessInfo.processInfo.arguments.contains("-TripDetailPreview") {
                TripDetailPreview()
            } else if ProcessInfo.processInfo.arguments.contains("-MapHeroPreview") {
                MapHeroPreview()
                    .preferredColorScheme(.dark)
            } else {
                appRoot
            }
            }
            // Previews measure the window like appRoot does.
            .tracksWindowSize()
            #else
            appRoot
            #endif
        }
    }

    @ViewBuilder
    private var appRoot: some View {
            ZStack {
                VeloseeteBackground()
                RootView()

                if splash.isShowing, splash.mode != .skip {
                    SplashView(mode: splash.mode, isAppReady: isAppReady) {
                        splash.finish()
                    }
                    .transition(.opacity)
                    .zIndex(10)
                }
            }
            .tracksWindowSize()
            .environmentObject(authService)
            .environmentObject(dataStore)
            .environmentObject(tripPermissions)
            .environmentObject(tripPermissionsStore)
            .environmentObject(profileAvatarStore)
            .environmentObject(vehiclePhotoStore)
            .environmentObject(tripRecorder)
            .environmentObject(appearance)
            .preferredColorScheme(appearance.mode.colorScheme)
            .tint(VS.Color.accentInk)
            .toggleStyle(.veloseete)
            .onOpenURL { url in
                // Live Activity / widget taps carry a veloseete:// link — skip the greeting.
                if VeloseeteLink.isOwn(url) {
                    splash.skip()
                    return
                }
                GIDSignIn.sharedInstance.handle(url)
            }
            .task(id: authService.userId) {
                profileAvatarStore.load(userId: authService.userId)
            }
            .onAppear {
                TrackyAppIcon.syncFromStorage()
                profileAvatarStore.reloadIfNeeded(userId: authService.userId)
                if authService.isAuthenticated {
                    tripRecorder.resumeBackgroundWatchingIfNeeded()
                }
                tripRecorder.refreshPendingReviewReminders()
                if dataStore.isLoaded {
                    VehicleInsightScheduler.shared.refresh(using: dataStore)
                    dataStore.refreshHomeWidgets()
                }
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                TrackyAppIcon.syncFromStorage()
                profileAvatarStore.reloadIfNeeded(userId: authService.userId)
                if authService.isAuthenticated {
                    tripRecorder.resumeBackgroundWatchingIfNeeded()
                }
                tripRecorder.refreshPendingReviewReminders()
                if dataStore.isLoaded {
                    VehicleInsightScheduler.shared.refresh(using: dataStore)
                    dataStore.refreshHomeWidgets()
                }
            }
            .onChange(of: dataStore.isLoaded) { _, loaded in
                guard loaded else { return }
                VehicleInsightScheduler.shared.refresh(using: dataStore)
                syncTripRecorderVehicle()
            }
            // The review queue changing (drive finished, confirmed, or
            // discarded) shifts the fuel-range picture too.
            .onChange(of: tripRecorder.pendingSaves) { _, _ in
                guard dataStore.isLoaded else { return }
                VehicleInsightScheduler.shared.refresh(using: dataStore)
            }
            .onChange(of: dataStore.currentVehicle?.id) { _, _ in
                syncTripRecorderVehicle()
            }
            .onChange(of: tripPermissionsStore.hasCompletedOnboarding) { _, _ in
                syncTripRecorderVehicle()
            }
    }

    /// What RootView needs to paint something real: auth settled, and data loaded when signed in.
    private var isAppReady: Bool {
        !authService.isCheckingAuth && (!authService.isAuthenticated || dataStore.isLoaded)
    }

    private func syncTripRecorderVehicle() {
        guard dataStore.isLoaded, authService.isAuthenticated else { return }
        if let vehicle = dataStore.currentVehicle {
            tripRecorder.configure(
                vehicleId: vehicle.id,
                vehicleName: vehicle.nickname,
                currentOdometer: vehicle.currentOdometer,
                driverName: dataStore.userName,
                baselineL100: DriveMoodBaseline.resolve(
                    vehicle: vehicle,
                    logs: dataStore.fuelLogs,
                    manufacturerStandard: dataStore.manufacturerStandard
                )
            )
            tripRecorder.resumeBackgroundWatchingIfNeeded()
        } else if tripPermissionsStore.hasCompletedOnboarding {
            tripRecorder.configureGuestTracking(driverName: dataStore.userName)
        }
        if dataStore.isLoaded {
            VehicleInsightScheduler.shared.refresh(using: dataStore)
            dataStore.refreshHomeWidgets()
        }
    }

    private static func configureChrome() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(VS.Color.bgPrimary)
        nav.titleTextAttributes = [
            .foregroundColor: UIColor(VS.Color.textPrimary),
            .font: UIFont(name: "SpaceGrotesk-SemiBold", size: 17) ?? .systemFont(ofSize: 17, weight: .semibold)
        ]
        nav.largeTitleTextAttributes = [
            .foregroundColor: UIColor(VS.Color.textPrimary),
            .font: UIFont(name: "SpaceGrotesk-Bold", size: 28) ?? .systemFont(ofSize: 28, weight: .bold)
        ]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(VS.Color.accentInk)

        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = UIColor(VS.Color.navPill)
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab

        UITableView.appearance().backgroundColor = UIColor(VS.Color.bgPrimary)
        UICollectionView.appearance().backgroundColor = UIColor(VS.Color.bgPrimary)

        // Lime track, black handle — never white-on-lime.
        UISwitch.appearance().onTintColor = UIColor(VS.Color.accent)
        UISwitch.appearance().thumbTintColor = UIColor(VS.Color.navPill)
    }
}
