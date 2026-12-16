import SwiftUI

struct RootView: View {
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var tripPermissionsStore: TripPermissionsStore
    @State private var showSlowLoadHint = false
    /// User chose to continue without adding a car — drives still track with the default sedan puck.
    @State private var forceContinueWithoutGarage = false

    var body: some View {
        ZStack {
            Group {
                if auth.isCheckingAuth {
                    LoadingView(
                        message: showSlowLoadHint
                            ? "Still signing you in…"
                            : nil
                    )
                } else if !auth.isAuthenticated {
                    AuthView()
                } else if store.isLoading && !store.isLoaded {
                    LoadingView(
                        message: showSlowLoadHint
                            ? "Still reaching Veloseete.\nYou can retry if this is taking too long."
                            : nil,
                        retryTitle: showSlowLoadHint ? "Retry" : nil,
                        onRetry: showSlowLoadHint ? { Task { await reload() } } : nil
                    )
                } else if !tripPermissionsStore.hasCompletedOnboarding {
                    TripPermissionsOnboardingView()
                } else if store.loadError != nil && store.vehicles.isEmpty && store.isLoaded && !forceContinueWithoutGarage {
                    FirstVehicleSyncRecoveryView(
                        onRetry: { Task { await reload() } },
                        onContinueEmpty: {
                            withAnimation(.easeOut(duration: 0.25)) {
                                forceContinueWithoutGarage = true
                            }
                        }
                    )
                } else {
                    VStack(spacing: 0) {
                        if !store.loadWarnings.isEmpty, store.vehicles.isEmpty == false,
                           store.loadWarnings.contains(where: { $0.localizedCaseInsensitiveContains("timed out") || $0.localizedCaseInsensitiveContains("network") }) {
                            connectionBanner(
                                store.loadWarnings.joined(separator: "\n"),
                                retry: { Task { await reload() } }
                            )
                        }
                        MainTabShell()
                    }
                }
            }
        }
        .task(id: auth.user?.uid) {
            showSlowLoadHint = false
            forceContinueWithoutGarage = false
            tripPermissionsStore.bind(userId: auth.user?.uid)
            TripRecordingService.shared.bind(userId: auth.user?.uid)
            guard let uid = auth.user?.uid else {
                store.clear()
                return
            }
            await store.loadAll(userId: uid)
        }
        .task(id: loadingIdentity) {
            showSlowLoadHint = false
            guard isBlockingOnNetwork else { return }
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard !Task.isCancelled, isBlockingOnNetwork else { return }
            showSlowLoadHint = true
        }
    }

    private var loadingIdentity: String {
        "\(auth.isCheckingAuth)-\(store.isLoading)-\(store.isLoaded)-\(auth.user?.uid ?? "none")"
    }

    private var isBlockingOnNetwork: Bool {
        auth.isCheckingAuth || (auth.isAuthenticated && store.isLoading && !store.isLoaded)
    }

    private func reload() async {
        guard let uid = auth.user?.uid else { return }
        showSlowLoadHint = false
        await store.loadAll(userId: uid)
    }

    private func connectionBanner(_ text: String, retry: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: VS.Spacing.sm) {
            Text(text)
                .font(VS.TextStyle.caption())
                .foregroundStyle(VS.Color.error)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Retry", action: retry)
                .font(VS.TextStyle.caption(.semibold))
                .foregroundStyle(VS.Color.navPill)
                .padding(.horizontal, VS.Spacing.snug)
                .padding(.vertical, VS.Spacing.tight)
                .background(VS.Color.accent, in: Capsule())
        }
        .padding(VS.Spacing.sm)
        .frame(maxWidth: .infinity)
        .background(VS.Color.error.opacity(0.12))
    }
}

private struct LoadingView: View {
    var message: String? = nil
    var retryTitle: String? = nil
    var onRetry: (() -> Void)? = nil

    var body: some View {
        ZStack {
            VeloseeteBackground()

            VStack(spacing: VS.Spacing.relaxed) {
                Image("VeloseeteMark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 88, height: 88)
                    .accessibilityLabel("Veloseete is loading")

                if let message {
                    Text(message)
                        .font(VS.TextStyle.callout())
                        .foregroundStyle(VS.Color.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .transition(.opacity)
                }

                if let retryTitle, let onRetry {
                    Button(retryTitle, action: onRetry)
                        .font(VS.TextStyle.callout(.semibold))
                        .foregroundStyle(VS.Color.navPill)
                        .padding(.horizontal, VS.Spacing.relaxed)
                        .padding(.vertical, VS.Spacing.snug)
                        .background(VS.Color.accent, in: Capsule())
                }
            }
        }
        .animation(.easeOut(duration: 0.25), value: message != nil)
    }
}
