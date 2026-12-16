import SwiftUI

/// The one segmented control. Full width, equal halves, 14pt labels, 10pt vertical padding.
/// Pages choose a surface; they never restyle the control itself.
///
///     VSSegmentedControl(items: Tab.allCases, selection: $tab, style: .surface) { item, isSelected in
///         Text(item.title)
///     }
struct VSSegmentedControl<Item: Hashable, Label: View>: View {
    enum Style {
        /// Solid card-coloured track. Use on plain pages.
        case surface
        /// Frosted track with a shadow. Use over the map.
        case map
    }

    let items: [Item]
    @Binding var selection: Item
    var style: Style = .surface
    var animation: Animation = .snappy(duration: 0.3)
    @ViewBuilder var label: (Item, Bool) -> Label
    @Namespace private var pillSpace

    var body: some View {
        HStack(spacing: VS.Spacing.xxs) {
            ForEach(items, id: \.self) { item in
                let isSelected = item == selection
                Button {
                    guard !isSelected else { return }
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(animation) { selection = item }
                } label: {
                    label(item, isSelected)
                        .font(VS.TextStyle.subheadline(.semibold))
                        .foregroundStyle(isSelected ? VS.Color.navPill : VS.Color.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, VS.Spacing.snug)
                        .contentShape(Rectangle())
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(VS.Color.accent)
                                    .matchedGeometryEffect(id: "selectedPill", in: pillSpace)
                            }
                        }
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(VS.Spacing.xxs)
        .background { track }
        .clipShape(Capsule())
        .modifier(MapShadow(enabled: style == .map))
        .contentShape(Capsule())
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var track: some View {
        switch style {
        case .surface:
            Capsule()
                .fill(VS.Color.surface)
                .overlay(Capsule().strokeBorder(VS.Color.hairline, lineWidth: 1))
        case .map:
            Capsule()
                .fill(.regularMaterial)
                .overlay { Capsule().fill(Color.vsMapChrome) }
                .overlay { Capsule().stroke(Color.vsInk(0.12), lineWidth: 1) }
        }
    }

    private struct MapShadow: ViewModifier {
        let enabled: Bool
        func body(content: Content) -> some View {
            if enabled { content.shadow(color: .black.opacity(0.28), radius: 12, y: 4) } else { content }
        }
    }
}
