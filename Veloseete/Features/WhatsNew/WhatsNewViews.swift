import SwiftUI

// MARK: - Announcement (full screen, one feature per page)

struct WhatsNewAnnouncementView: View {
    let features: [WhatsNew.Feature]
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var appearance = AppearanceStore.shared
    @State private var page = 0

    private var isLast: Bool { page >= features.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("New in Veloseete")
                    .font(VS.TextStyle.label())
                    .foregroundStyle(VS.Color.accentInk)
                    .textCase(.uppercase)
                Spacer()
                Button("Skip") { finish() }
                    .font(VS.TextStyle.subheadline(.semibold))
                    .foregroundStyle(VS.Color.textSecondary)
                    .opacity(isLast ? 0 : 1)
            }
            .padding(.horizontal, VS.Spacing.lg)
            .padding(.top, VS.Spacing.relaxed)

            TabView(selection: $page) {
                ForEach(Array(features.enumerated()), id: \.element.id) { index, feature in
                    featurePage(feature)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .onChange(of: page) { _, new in
                if features.indices.contains(new) { WhatsNew.markSeen([features[new]]) }
            }

            VStack(spacing: VS.Spacing.relaxed) {
                if features.count > 1 {
                    HStack(spacing: 7) {
                        ForEach(features.indices, id: \.self) { i in
                            Capsule()
                                .fill(i == page ? VS.Color.accentInk : Color.vsInk(0.18))
                                .frame(width: i == page ? 22 : 7, height: 7)
                        }
                    }
                    .animation(.snappy(duration: 0.25), value: page)
                }
                PrimaryCTAButton(title: isLast ? "Got it" : "Next", icon: nil) {
                    if isLast {
                        finish()
                    } else {
                        withAnimation(.snappy) { page += 1 }
                    }
                }
            }
            .padding(.horizontal, VS.Spacing.lg)
            .padding(.bottom, VS.Spacing.module)
        }
        .veloseetePage()
        // A full-screen cover doesn't follow the root's scheme live, and this page has the picker on it.
        .preferredColorScheme(appearance.mode.colorScheme)
        .onAppear {
            if let first = features.first { WhatsNew.markSeen([first]) }
        }
    }

    private func finish() {
        WhatsNew.markSeen(features)
        dismiss()
    }

    private func featurePage(_ feature: WhatsNew.Feature) -> some View {
        VStack(spacing: VS.Spacing.card) {
            Spacer(minLength: 0)
            WhatsNewArt(art: feature.art)
                .frame(maxWidth: .infinity)
                .frame(height: 300)
                .padding(.top, VS.Spacing.xs)

            VStack(spacing: VS.Spacing.snug) {
                Text(feature.title)
                    .font(VS.TextStyle.title())
                    .foregroundStyle(VS.Color.textPrimary)
                    .multilineTextAlignment(.center)
                Text(feature.detail)
                    .font(VS.TextStyle.callout())
                    .foregroundStyle(VS.Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, VS.Spacing.module)

            if feature.action == .appearancePicker {
                Picker("Appearance", selection: $appearance.mode) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, VS.Spacing.lg)
            }
            Spacer(minLength: 0)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Illustrations

struct WhatsNewArt: View {
    let art: WhatsNew.Art

    var body: some View {
        switch art {
        case .appearance: appearanceArt
        case .obd: symbolArt("dot.radiowaves.left.and.right", "OBD")
        case .lists: symbolArt("list.bullet.rectangle", "Lists")
        }
    }

    private func symbolArt(_ symbol: String, _ label: String) -> some View {
        ZStack {
            Circle().fill(VS.Color.accent.opacity(0.35)).frame(width: 220, height: 220)
            Image(systemName: symbol)
                .font(VS.TextStyle.Symbol.hero(.semibold))
                .foregroundStyle(VS.Color.accentInk)
        }
        .accessibilityHidden(true)
    }

    /// A phone drawn half dark, half light, with the lime tile and rows each side shares.
    private var appearanceArt: some View {
        ZStack {
            Circle()
                .fill(VS.Color.accent.opacity(0.28))
                .frame(width: 270, height: 270)
                .blur(radius: 24)

            HStack(spacing: 0) {
                half(dark: true)
                half(dark: false)
            }
            .frame(width: 210, height: 280)
            .clipShape(RoundedRectangle(cornerRadius: VS.Radius.modal, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VS.Radius.modal, style: .continuous)
                    .strokeBorder(Color.vsInk(0.14), lineWidth: 1.5)
            )
            .shadow(color: .black.opacity(0.18), radius: 22, y: 12)

            // The seam: a sun and moon bubble sitting on it.
            ZStack {
                Circle().fill(VS.Color.surface).frame(width: 58, height: 58)
                    .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
                HStack(spacing: 2) {
                    Image(systemName: "moon.fill").foregroundStyle(Color(hex: 0x3A3F5C))
                    Image(systemName: "sun.max.fill").foregroundStyle(Color(hex: 0xF2A900))
                }
                .font(VS.TextStyle.Symbol.body(.bold))
            }
        }
        .accessibilityHidden(true)
    }

    private func half(dark: Bool) -> some View {
        let bg = dark ? Color(hex: 0x0B0E0B) : Color(hex: 0xE9EAE6)
        let card = dark ? Color(hex: 0x1C1C1E) : Color.white
        let ink = dark ? Color.white : Color(hex: 0x111311)
        let lime = dark ? Color(hex: 0xD9FC55) : Color(hex: 0xBFD94E)
        return ZStack(alignment: .top) {
            bg
            VStack(alignment: .leading, spacing: VS.Spacing.sm) {
                Capsule().fill(ink.opacity(0.85)).frame(width: 56, height: 9)
                Capsule().fill(ink.opacity(0.3)).frame(width: 40, height: 6)
                RoundedRectangle(cornerRadius: VS.Radius.control, style: .continuous)
                    .fill(lime)
                    .frame(height: 76)
                    .overlay(alignment: .topLeading) {
                        Capsule().fill(Color(hex: 0x111311)).frame(width: 34, height: 8).padding(VS.Spacing.row)
                    }
                ForEach(0..<2, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: VS.Radius.compact, style: .continuous)
                        .fill(card)
                        .frame(height: 44)
                        .overlay(alignment: .leading) {
                            HStack(spacing: VS.Spacing.xs) {
                                Circle().fill(lime.opacity(0.9)).frame(width: 18, height: 18)
                                Capsule().fill(ink.opacity(0.5)).frame(width: 30, height: 6)
                            }
                            .padding(.leading, VS.Spacing.snug)
                        }
                }
                Spacer(minLength: 0)
                Capsule()
                    .fill(dark ? Color(hex: 0x020206) : Color(hex: 0xFBFBF8))
                    .frame(height: 30)
                    .overlay(Capsule().strokeBorder(ink.opacity(0.08), lineWidth: 1))
            }
            .padding(.horizontal, VS.Spacing.sm)
            .padding(.top, 26)
            .padding(.bottom, VS.Spacing.row)
        }
        .frame(width: 105, height: 280)
    }
}

// MARK: - Changelog

struct ChangelogView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var announcement: [WhatsNew.Feature] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: VS.Spacing.floatStack) {
                    VStack(alignment: .leading, spacing: VS.Spacing.tight) {
                        Text("What's new")
                            .font(VS.TextStyle.title())
                            .foregroundStyle(VS.Color.textPrimary)
                        Text("Everything that has changed in Veloseete, newest first.")
                            .font(VS.TextStyle.callout())
                            .foregroundStyle(VS.Color.textSecondary)
                    }

                    ForEach(WhatsNew.releases.filter { $0.build <= WhatsNew.currentBuild || WhatsNew.currentBuild == 0 }) { release in
                        releaseCard(release)
                    }
                }
                .padding(.horizontal, VS.Spacing.lg)
                .padding(.top, VS.Spacing.xs)
                .padding(.bottom, VS.Spacing.xl)
            }
            .veloseetePage()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ModalCloseButton { dismiss() }
                }
            }
        }
        .veloseeteSheet()
        .fullScreenCover(isPresented: Binding(get: { !announcement.isEmpty }, set: { if !$0 { announcement = [] } })) {
            WhatsNewAnnouncementView(features: announcement)
        }
    }

    private func releaseCard(_ release: WhatsNew.Release) -> some View {
        VStack(alignment: .leading, spacing: VS.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("Build \(release.build)")
                    .font(VS.TextStyle.label())
                    .foregroundStyle(VS.Color.accentInk)
                    .textCase(.uppercase)
                Spacer()
                Text(release.date)
                    .font(VS.TextStyle.caption())
                    .foregroundStyle(VS.Color.textTertiary)
            }
            Text(release.headline)
                .font(VS.TextStyle.title2(.semibold))
                .foregroundStyle(VS.Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 9) {
                ForEach(release.notes, id: \.self) { note in
                    HStack(alignment: .top, spacing: VS.Spacing.snug) {
                        Circle().fill(VS.Color.accent).frame(width: 7, height: 7).padding(.top, 7)
                        Text(note)
                            .font(VS.TextStyle.callout())
                            .foregroundStyle(VS.Color.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if !release.features.isEmpty {
                Button {
                    announcement = release.features
                } label: {
                    HStack(spacing: VS.Spacing.tight) {
                        Image(systemName: "sparkles")
                        Text("Replay the announcement")
                    }
                    .font(VS.TextStyle.subheadline(.semibold))
                    .foregroundStyle(VS.Color.navPill)
                    .padding(.horizontal, VS.Spacing.row)
                    .padding(.vertical, 9)
                    .background(VS.Color.accent, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(VS.Spacing.relaxed)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}
