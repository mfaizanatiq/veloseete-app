import SwiftUI

/// Design tokens mirrored 1:1 from Velocity-app (`tailwind.config.ts` + `globals.css`)
enum VS {
    enum Color {
        // Dark is the original palette; light is soft warm grey with white cards,
        // the same lime as a fill, and near-black ink.
        static let bgPrimary = SwiftUI.Color.vsDynamic(dark: 0x0B0E0B, light: 0xE9EAE6)
        static let bgSecondary = SwiftUI.Color.vsDynamic(dark: 0x12160E, light: 0xF3F3F0)
        static let bgTertiary = SwiftUI.Color.vsDynamic(dark: 0x2A2F4A, light: 0xDADCE4)
        static let input = SwiftUI.Color.vsDynamic(dark: 0x020206, light: 0xFFFFFF)
        /// Cards, panels and popovers.
        static let surface = SwiftUI.Color.vsDynamic(dark: 0x161916, light: 0xFFFFFF)
        static let surfaceElevated = SwiftUI.Color.vsDynamic(dark: 0x1C1C1E, light: 0xF7F7F4)
        /// Lime as a fill (buttons, tracks, highlights). Pair with `navPill` ink on top.
        static let accent = SwiftUI.Color.vsDynamic(dark: 0xD9FC55, light: 0xBFD94E)
        /// The same lime resolved for a scheme you read from outside a forced-dark region,
        /// so dark artwork cards still match the lime used everywhere else on the page.
        static func accent(for scheme: ColorScheme) -> SwiftUI.Color {
            SwiftUI.Color(hex: scheme == .dark ? 0xD9FC55 : 0xBFD94E)
        }
        /// Route lines drawn over maps (lime on dark maps, violet with a white edge on light maps).
        static let route = SwiftUI.Color.vsDynamic(dark: 0xD9FC55, light: 0x5B3DF5)
        /// A white edge under the route line in light mode, so the violet reads on land, parks and water alike. Clear in dark.
        static let routeCasing = SwiftUI.Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? .clear : UIColor(white: 1.0, alpha: 0.95)
        })
        static let routeCore = SwiftUI.Color.vsDynamic(dark: 0xFFFFFF, light: 0xE6E0FF)
        /// Lime as text or an icon on the page: stays lime on dark, deepens on light for contrast.
        static let accentInk = SwiftUI.Color.vsDynamic(dark: 0xD9FC55, light: 0x4B6600)
        static let accentSecondary = SwiftUI.Color.vsDynamic(dark: 0x5FED9A, light: 0x0E7C45)
        static let textPrimary = SwiftUI.Color.vsDynamic(dark: 0xFFFFFF, light: 0x111311)
        static let textSecondary = SwiftUI.Color.vsDynamic(dark: 0xB8C5D6, light: 0x464E5C)
        static let textTertiary = SwiftUI.Color.vsDynamic(dark: 0x7A8A9E, light: 0x5C6472)
        static let success = SwiftUI.Color.vsDynamic(dark: 0x4ADE80, light: 0x14703A)
        static let error = SwiftUI.Color.vsDynamic(dark: 0xF87171, light: 0xC21F1F)
        static let warning = SwiftUI.Color.vsDynamic(dark: 0xFBBF24, light: 0xD97706)
        /// Amber as text. `warning` is for fills, dots and icons; on light surfaces it is only 3:1,
        /// so words use this deeper amber (4.5:1+).
        static let warningInk = SwiftUI.Color.vsDynamic(dark: 0xFBBF24, light: 0xA94E08)
        /// Card fills used by `.glassCard()`. One place, so a card reads the same however it is built.
        static let cardFill = SwiftUI.Color.vsDynamic(dark: 0x161618, light: 0xF8F8F5)
        static let cardFillRaised = SwiftUI.Color.vsDynamic(dark: 0x1C1C1E, light: 0xFFFFFF)
        static let routeEnd = SwiftUI.Color(hex: 0xFF6B4A)
        /// Near-black ink and nav pill: the same in both modes (it sits on lime or floats as a dark pill).
        static let navPill = SwiftUI.Color(hex: 0x020206)
        static let navActive = SwiftUI.Color(hex: 0x101012)
        static let metricInset = SwiftUI.Color.vsInk(0.05)
        static let hairline = SwiftUI.Color.vsInk(0.10)
        static let hairlineStrong = SwiftUI.Color.vsInk(0.14)
        static let sheen = SwiftUI.Color.vsInk(0.08)
        static let divider = SwiftUI.Color.vsInk(0.08)
        static let chip = SwiftUI.Color.vsInk(0.06)
        static let controlDisabled = SwiftUI.Color.vsInk(0.04)
    }

    enum Radius {
        /// Soft glass surfaces
        static let glass: CGFloat = 32
        /// Primary cards / panels — squircle language from product refs
        static let card: CGFloat = 32
        /// Large floating drawers / map sheets
        static let panel: CGFloat = 36
        /// Nested metric tiles inside cards
        static let metric: CGFloat = 20
        static let input: CGFloat = 26
        static let pill: CGFloat = 999
        static let sheet: CGFloat = 40
        /// Selectable chips / segmented controls
        static let chip: CGFloat = 20
        // Intermediate steps, named so call sites stop hand-typing values.
        static let tiny: CGFloat = 10
        static let compact: CGFloat = 14
        static let control: CGFloat = 16
        static let row: CGFloat = 18
        static let field: CGFloat = 22
        static let hero: CGFloat = 28
        static let modal: CGFloat = 34
        static let device: CGFloat = 38
    }

    enum Spacing {
        // Base steps. Every hand-typed gap in the app maps onto one of these.
        static let xxs: CGFloat = 4
        static let tight: CGFloat = 6
        static let snug: CGFloat = 10
        static let relaxed: CGFloat = 18
        static let roomy: CGFloat = 20
        static let xl: CGFloat = 40
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        /// Page vertical rhythm — between header, cards, and titled sections
        static let module: CGFloat = 28
        /// Alias used by tab page stacks
        static let floatStack: CGFloat = module
        /// Between major titled blocks (same as module for one consistent beat)
        static let section: CGFloat = module
        /// Title → content inside a section
        static let stack: CGFloat = 12
        /// Card internal padding
        static let card: CGFloat = 22
        /// Dense list / row vertical padding
        static let row: CGFloat = 14
        /// Narrow scrim between floating surfaces and the device frame
        static let frameGutter: CGFloat = 10
        /// Page content inset (matches floating scrim language)
        static let pageInset: CGFloat = 16
        static let sheetInset: CGFloat = 20
        /// Gap between sibling floating cards in a row
        static let gutter: CGFloat = 12
    }

    /// Screen-shape rules: one phone-width column, wherever the window is wider.
    enum Layout {
        /// Pages and sheets stop growing here (iPhone Duo inner screen, larger windows)
        /// and centre — Veloseete reads as a phone-width column of floating cards.
        static let readableWidth: CGFloat = 600
        /// Floating panels over the Trips map stay this wide at most.
        static let floatingPanelWidth: CGFloat = 560
        /// At this width (iPhone Duo unfolded) the app switches to wide mode:
        /// right-side nav rail, two-column tabs, Trips side panel.
        static let wideMinWidth: CGFloat = 700
        /// Wide-mode two-column pages stop growing here.
        static let wideContentWidth: CGFloat = 1_000
        /// Trips side panel width in wide mode.
        static let sidePanelWidth: CGFloat = 400

        static func isWide(_ size: CGSize) -> Bool { size.width >= wideMinWidth }

        /// Current key-window size — a fallback before the root has measured.
        static var keyWindowSize: CGSize {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
            return window?.bounds.size ?? CGSize(width: 402, height: 874)
        }
    }

    /// The type scale lives in `Shared/TextStyle.swift` so widgets use it too.
    typealias TextStyle = VSTextStyle
}

extension Color {
    /// A colour that resolves per appearance, so every screen follows Light / Dark.
    static func vsDynamic(dark: UInt, light: UInt) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .light ? light : dark
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }

    /// Frosted chrome floating over maps: smoked glass in dark, milky white in light.
    static var vsMapChrome: Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .light
            ? UIColor.white.withAlphaComponent(0.72) : UIColor.black.withAlphaComponent(0.42) })
    }

    /// Soft card shadow in light mode only.
    static var vsShadow: Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .light ? UIColor.black.withAlphaComponent(0.07) : .clear })
    }

    /// Ink for dividers, outlines and faint fills: white-on-dark, black-on-light.
    static func vsInk(_ opacity: Double) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .light
                ? UIColor.black.withAlphaComponent(min(1, opacity * 0.8))
                : UIColor.white.withAlphaComponent(opacity)
        })
    }

    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

/// Flat card surface — solid fill, large radius, no ambient glass.
struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = VS.Radius.card
    var elevated: Bool = false
    var bordered: Bool = false

    private var fill: Color {
        elevated ? VS.Color.cardFillRaised : VS.Color.cardFill
    }

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(fill)
                    .shadow(color: Color.vsShadow, radius: 14, y: 5)
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

/// web metric tile: `bg-white/5 border border-white/10 rounded-xl`
struct MetricInset: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: VS.Radius.metric, style: .continuous)
                    .fill(VS.Color.metricInset)
            )
            .overlay(
                RoundedRectangle(cornerRadius: VS.Radius.metric, style: .continuous)
                    .strokeBorder(VS.Color.hairline, lineWidth: 1)
            )
    }
}

/// web input `#020206` with optional lime focus ring — large touch targets
struct VSInputField: ViewModifier {
    var focused: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: VS.Radius.input, style: .continuous)
                    .fill(VS.Color.input)
            )
            .overlay(
                RoundedRectangle(cornerRadius: VS.Radius.input, style: .continuous)
                    .strokeBorder(
                        focused ? VS.Color.accentInk : Color.vsInk(0.08),
                        lineWidth: focused ? 1.5 : 1
                    )
            )
    }
}

/// Shared selectable chip — roomy for forms (fuel, garage, profile).
/// Pass `compact: true` for list filters and other dense bars.
struct VSSelectableChip: View {
    let title: String
    let selected: Bool
    var compact: Bool = false
    var action: () -> Void

    var body: some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            Text(title)
                .font((compact ? VS.TextStyle.footnote(.semibold) : VS.TextStyle.body(.semibold)))
                .lineLimit(1)
                .padding(.horizontal, compact ? 14 : 18)
                .padding(.vertical, compact ? 10 : 14)
                .background(Capsule(style: .continuous).fill(selected ? VS.Color.accent : VS.Color.chip))
                .foregroundStyle(selected ? VS.Color.navPill : VS.Color.textSecondary)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(selected ? Color.clear : VS.Color.hairline, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

/// Lime track + black handle — white thumbs on accent look washed out.
struct VSToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label
            Spacer(minLength: 0)
            toggleTrack(isOn: configuration.isOn)
                .onTapGesture {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.snappy(duration: 0.22)) {
                        configuration.isOn.toggle()
                    }
                }
                .accessibilityAddTraits(.isButton)
        }
    }

    private func toggleTrack(isOn: Bool) -> some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule(style: .continuous)
                .fill(isOn ? VS.Color.accent : Color.vsInk(0.14))
                .frame(width: 52, height: 32)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(isOn ? Color.clear : VS.Color.hairline, lineWidth: 1)
                )

            Circle()
                .fill(VS.Color.navPill)
                .frame(width: 26, height: 26)
                .padding(3)
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        }
        .frame(width: 52, height: 32)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

extension ToggleStyle where Self == VSToggleStyle {
    static var veloseete: VSToggleStyle { VSToggleStyle() }
}

/// Lime primary CTA — flat pill, no ambient glow stack.
struct PrimaryCTAStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.88 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Canonical Veloseete primary action. Fuel established this visual language;
/// every feature uses this component instead of recreating a lime button.
struct PrimaryCTAButton: View {
    let title: String
    var icon: VSIconName? = nil
    var isLoading = false
    var isEnabled = true
    var action: () -> Void

    init(
        title: String = TrackyVoice.Soft.addFillCTA,
        icon: VSIconName? = .gasPump,
        isLoading: Bool = false,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isLoading = isLoading
        self.isEnabled = isEnabled
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if isLoading {
                    ProgressView().tint(VS.Color.navPill)
                } else if let icon {
                    VSIcon(icon: icon, size: 22, weight: .fill, tint: VS.Color.navPill)
                }
                Text(title)
                    .font(VS.TextStyle.title3(.semibold))
            }
            .foregroundStyle(VS.Color.navPill)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .padding(.horizontal, 8)
            .background(
                Capsule(style: .continuous)
                    .fill(VS.Color.accent.opacity(isEnabled ? 1 : 0.35))
            )
        }
        .buttonStyle(PrimaryCTAStyle())
        .disabled(!isEnabled || isLoading)
    }
}

extension View {
    func glassCard(radius: CGFloat = VS.Radius.card, elevated: Bool = false, bordered: Bool = true) -> some View {
        modifier(GlassCard(cornerRadius: radius, elevated: elevated, bordered: bordered))
    }

    func metricInset() -> some View {
        modifier(MetricInset())
    }

    func vsInputField(focused: Bool = false) -> some View {
        modifier(VSInputField(focused: focused))
    }

    /// Standard atmospheric surface for every full-screen app destination.
    func veloseetePage() -> some View {
        background { VeloseeteBackground() }
    }

    /// Tab page width: full-bleed for the Trips map, otherwise a centred column —
    /// phone-width normally, wider when the page lays out in two columns.
    func tabContentWidth(fullBleed: Bool, twoColumn: Bool = false) -> some View {
        frame(maxWidth: fullBleed ? .infinity : (twoColumn ? VS.Layout.wideContentWidth : VS.Layout.readableWidth))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// For tab pages wrapped in a NavigationStack: in wide mode the shell has already
    /// cleared the side safe areas with padding, but UIKit re-applies them inside the
    /// stack — which made Driver narrower than Fuels and Service.
    func wideTabSafeArea(_ isWide: Bool) -> some View {
        ignoresSafeArea(.container, edges: isWide ? .horizontal : [])
    }

    /// Cap to a phone-width column and centre it; no-op on regular iPhones.
    func readableWidth(_ width: CGFloat = VS.Layout.readableWidth) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }

    /// Measures the window once at the root and shares it as `\.windowSize`, so
    /// layouts follow fold / unfold instead of a size read once at launch.
    func tracksWindowSize() -> some View {
        modifier(WindowSizeReader())
    }

    /// Float a surface inside the frame scrim (narrow gutter on all sides).
    func floatingInFrame(
        radius: CGFloat = VS.Radius.panel,
        bottomClearance: CGFloat = VS.Spacing.frameGutter
    ) -> some View {
        modifier(FloatingInFrame(radius: radius, bottomClearance: bottomClearance))
    }

    /// Standard presentation chrome shared by all sheets and modals.
    /// `allowsWide`: the sheet has its own wide layout (e.g. drive details), so skip the column cap.
    func veloseeteSheet(allowsWide: Bool = false) -> some View {
        readableWidth(allowsWide ? .infinity : VS.Layout.readableWidth)
            // Wide screens (Duo unfolded) open sheets centred, iOS-style; phones unchanged.
            .modifier(CenteredSheetSizing(large: allowsWide))
            .presentationBackground(VS.Color.bgPrimary)
            .presentationCornerRadius(VS.Radius.sheet)
            .presentationDragIndicator(.visible)
            .modifier(SheetAppearance())
    }
}

/// A presented sheet has its own appearance preference boundary. Keep it
/// subscribed while open, including when the user returns to System.
private struct SheetAppearance: ViewModifier {
    @ObservedObject private var appearance = AppearanceStore.shared

    func body(content: Content) -> some View {
        content.preferredColorScheme(appearance.mode.colorScheme)
    }
}

/// Insets a panel so map / page chrome shows as a narrow scrim around it.
private struct FloatingInFrame: ViewModifier {
    var radius: CGFloat
    var bottomClearance: CGFloat

    func body(content: Content) -> some View {
        content
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .frame(maxWidth: VS.Layout.floatingPanelWidth)
            .padding(.horizontal, VS.Spacing.frameGutter)
            .padding(.bottom, bottomClearance)
            .frame(maxWidth: .infinity)
    }
}

/// Shared section title for tab screens — keeps vertical rhythm consistent.
struct VSSectionHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(VS.TextStyle.title2())
                .foregroundStyle(VS.Color.textPrimary)
            if let subtitle {
                Text(subtitle)
                    .font(VS.TextStyle.footnote())
                    .foregroundStyle(VS.Color.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Title + content with the shared section stack rhythm.
struct VSSection<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: VS.Spacing.stack) {
            VSSectionHeader(title: title, subtitle: subtitle)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Page chrome — flat charcoal, no ambient wash.
struct VeloseeteBackground: View {
    var body: some View {
        VS.Color.bgPrimary.ignoresSafeArea()
    }
}

/// System toolbar close — lets iOS apply liquid glass; don’t wrap in custom chrome.
struct ModalCloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
        }
        .accessibilityLabel("Close")
    }
}

/// Back control for pushed screens. Capsule chip so liquid-glass toolbar
/// circles can’t clip the title (e.g. “Driver” → “Dr”).
struct ModalBackButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left")
                    .font(VS.TextStyle.Symbol.body(.semibold))
                Text(title)
                    .font(VS.TextStyle.body(.semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(VS.Color.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Capsule(style: .continuous).fill(VS.Color.chip))
            .overlay(Capsule(style: .continuous).strokeBorder(VS.Color.hairline, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back to \(title)")
    }
}

private struct WindowSizeKey: EnvironmentKey {
    static var defaultValue: CGSize { VS.Layout.keyWindowSize }
}

extension EnvironmentValues {
    /// Full window size (safe areas included) — use instead of `UIScreen.main.bounds`.
    var windowSize: CGSize {
        get { self[WindowSizeKey.self] }
        set { self[WindowSizeKey.self] = newValue }
    }
}

private struct WindowSizeReader: ViewModifier {
    @State private var size = VS.Layout.keyWindowSize

    func body(content: Content) -> some View {
        content
            .environment(\.windowSize, size)
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { size = proxy.size }
                        .onChange(of: proxy.size) { _, newSize in size = newSize }
                }
                .ignoresSafeArea()
            }
    }
}

/// Two stacked groups on a phone; side by side in wide mode (iPhone Duo unfolded).
/// `leadingTitle` only shows in wide mode, so both columns open on a section title
/// and their first cards line up.
struct AdaptiveColumns<Leading: View, Trailing: View>: View {
    @Environment(\.windowSize) private var windowSize
    var spacing: CGFloat = VS.Spacing.floatStack
    var leadingTitle: String? = nil
    var leadingSubtitle: String? = nil
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        if VS.Layout.isWide(windowSize) {
            EqualColumns(spacing: VS.Spacing.gutter) {
                VStack(alignment: .leading, spacing: spacing) {
                    if let leadingTitle {
                        VSSectionHeader(title: leadingTitle, subtitle: leadingSubtitle)
                    }
                    leading()
                }
                VStack(alignment: .leading, spacing: spacing) { trailing() }
            }
        } else {
            VStack(alignment: .leading, spacing: spacing) {
                leading()
                trailing()
            }
        }
    }
}

/// Splits the width into equal columns, whatever the children would like — a
/// sideways carousel can't widen its column and break the grid.
struct EqualColumns: Layout {
    var spacing: CGFloat

    private func columnWidth(_ width: CGFloat, count: Int) -> CGFloat {
        guard count > 0 else { return 0 }
        return max(0, (width - spacing * CGFloat(count - 1)) / CGFloat(count))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 700
        let column = columnWidth(width, count: subviews.count)
        let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let column = columnWidth(bounds.width, count: subviews.count)
        for (index, subview) in subviews.enumerated() {
            let x = bounds.minX + CGFloat(index) * (column + spacing)
            subview.place(
                at: CGPoint(x: x, y: bounds.minY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: column, height: nil)
            )
        }
    }
}

extension EnvironmentValues {
    /// True when the window is in wide mode — the nav rail owns the profile button.
    var isWideLayout: Bool {
        VS.Layout.isWide(windowSize)
    }
}

/// Form-sized (or page-sized for rich sheets like drive details) centred sheets.
/// Only affects regular-width screens; compact iPhones keep full-width sheets.
private struct CenteredSheetSizing: ViewModifier {
    let large: Bool

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            if large {
                content.presentationSizing(.page)
            } else {
                content.presentationSizing(.form)
            }
        } else {
            content
        }
    }
}

// MARK: - Tap target

extension View {
    /// Grows the touch area to Apple's 44pt minimum without changing layout or drawing.
    /// Apply as the last modifier on a control's label.
    func vsTapTarget(_ side: CGFloat) -> some View {
        let inset = max(0, (44 - side) / 2)
        return padding(inset).contentShape(Rectangle()).padding(-inset)
    }
}
