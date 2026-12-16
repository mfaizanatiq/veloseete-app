import SwiftUI

/// Featured + searchable make catalog for garage / edit vehicle.
enum VehicleMakeCatalog {
    /// Quick chips — global favourites plus well-known Chinese brands.
    static let featured: [String] = [
        "Toyota", "Honda", "BYD", "Geely", "Chery", "MG", "Haval", "Changan",
        "BMW", "Mercedes-Benz", "Audi", "Hyundai", "Kia", "Nissan", "Ford", "Volkswagen"
    ]

    /// Full list for the More drawer (A–Z). Includes Chinese OEMs and sub-brands.
    static let all: [String] = [
        "Acura", "Aito", "Alfa Romeo", "Aston Martin", "Audi", "Avatr",
        "BAIC", "Bentley", "BMW", "Bugatti", "Buick", "BYD",
        "Cadillac", "Changan", "Chery", "Chevrolet", "Chrysler", "Citroën",
        "Denza", "Dodge", "Dongfeng",
        "Exeed",
        "Ferrari", "Fiat", "Ford",
        "GAC", "Geely", "Genesis", "GMC", "Great Wall",
        "Haval", "Honda", "Hongqi", "Hyundai",
        "IM Motors", "Infiniti", "Isuzu",
        "Jaecoo", "Jaguar", "Jeep",
        "Kia",
        "Lamborghini", "Land Rover", "Leapmotor", "Lexus", "Li Auto", "Lincoln", "Lotus", "Lynk & Co",
        "Maserati", "Mazda", "McLaren", "Mercedes-Benz", "MG", "Mini", "Mitsubishi",
        "NIO", "Nissan",
        "Omoda", "Ora",
        "Peugeot", "Polestar", "Porsche",
        "Ram", "Renault", "Rolls-Royce",
        "SAIC", "Seat", "Seres", "Skoda", "Smart", "Subaru", "Suzuki",
        "Tank", "Tesla", "Toyota",
        "Volkswagen", "Volvo", "Voyah",
        "Wuling",
        "Xiaomi", "XPeng",
        "Zeekr"
    ].sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }

    static func matches(_ query: String) -> [String] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return all }
        return all.filter { $0.localizedCaseInsensitiveContains(trimmed) }
    }
}

/// Horizontal make chips + More drawer (search). Choosing from More pins that make first.
struct VehicleMakeChipRow: View {
    @Binding var make: String
    @State private var showMore = false
    /// Make chosen from More — always shown as the leading chip while selected / sticky.
    @State private var pinnedMake: String?

    private var chips: [String] {
        var list = VehicleMakeCatalog.featured
        let pin = resolvedPin
        if let pin {
            list.removeAll { $0.caseInsensitiveCompare(pin) == .orderedSame }
            list.insert(pin, at: 0)
        }
        return list
    }

    private var resolvedPin: String? {
        if let pinnedMake, !pinnedMake.isEmpty { return pinnedMake }
        let current = make.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !current.isEmpty else { return nil }
        let inFeatured = VehicleMakeCatalog.featured.contains {
            $0.caseInsensitiveCompare(current) == .orderedSame
        }
        return inFeatured ? nil : current
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: VS.Spacing.xs) {
                ForEach(chips, id: \.self) { name in
                    VSSelectableChip(title: name, selected: isSelected(name)) {
                        select(name, pinFromMore: false)
                    }
                }
                VSSelectableChip(title: "More", selected: false) {
                    showMore = true
                }
            }
        }
        .sheet(isPresented: $showMore) {
            VehicleMakeSearchSheet(selectedMake: make) { chosen in
                select(chosen, pinFromMore: true)
            }
            .presentationDetents([.medium, .large])
            .veloseeteSheet()
        }
        .onAppear {
            syncPinFromCurrentMake()
        }
        .onChange(of: make) { _, _ in
            syncPinFromCurrentMake()
        }
    }

    private func isSelected(_ name: String) -> Bool {
        make.trimmingCharacters(in: .whitespacesAndNewlines)
            .caseInsensitiveCompare(name) == .orderedSame
    }

    private func select(_ name: String, pinFromMore: Bool) {
        UISelectionFeedbackGenerator().selectionChanged()
        make = name
        if pinFromMore {
            pinnedMake = name
        }
    }

    private func syncPinFromCurrentMake() {
        let current = make.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !current.isEmpty else { return }
        let inFeatured = VehicleMakeCatalog.featured.contains {
            $0.caseInsensitiveCompare(current) == .orderedSame
        }
        if !inFeatured {
            pinnedMake = current
        }
    }
}

private struct VehicleMakeSearchSheet: View {
    let selectedMake: String
    let onSelect: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var results: [String] {
        VehicleMakeCatalog.matches(query)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: VS.Spacing.snug) {
                    Image(systemName: "magnifyingglass")
                        .font(VS.TextStyle.Symbol.control(.semibold))
                        .foregroundStyle(VS.Color.textTertiary)
                    TextField("Search makes", text: $query)
                        .font(VS.TextStyle.bodyLarge())
                        .foregroundStyle(VS.Color.textPrimary)
                        .focused($searchFocused)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            VSIcon(icon: .x, size: 14, weight: .bold, tint: VS.Color.textTertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, VS.Spacing.row)
                .padding(.vertical, VS.Spacing.sm)
                .background(VS.Color.chip, in: RoundedRectangle(cornerRadius: VS.Radius.compact, style: .continuous))
                .padding(.horizontal, VS.Spacing.roomy)
                .padding(.top, VS.Spacing.xs)
                .padding(.bottom, VS.Spacing.sm)

                if results.isEmpty {
                    VStack(spacing: VS.Spacing.snug) {
                        Text("No matches")
                            .font(VS.TextStyle.title3())
                            .foregroundStyle(VS.Color.textPrimary)
                        Text("Try another spelling")
                            .font(VS.TextStyle.footnote())
                            .foregroundStyle(VS.Color.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(results, id: \.self) { name in
                                Button {
                                    onSelect(name)
                                    dismiss()
                                } label: {
                                    HStack {
                                        Text(name)
                                            .font(VS.TextStyle.headline(.semibold))
                                            .foregroundStyle(VS.Color.textPrimary)
                                        Spacer()
                                        if name.caseInsensitiveCompare(selectedMake) == .orderedSame {
                                            VSIcon(icon: .checkCircle, size: 18, weight: .fill, tint: VS.Color.accentInk)
                                        }
                                    }
                                    .padding(.horizontal, VS.Spacing.roomy)
                                    .padding(.vertical, VS.Spacing.row)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Rectangle()
                                    .fill(VS.Color.hairline.opacity(0.7))
                                    .frame(height: 1)
                                    .padding(.leading, VS.Spacing.roomy)
                            }
                        }
                        .padding(.bottom, VS.Spacing.module)
                    }
                }
            }
            .veloseetePage()
            .navigationTitle("Choose make")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(VS.Color.accentInk)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    searchFocused = true
                }
            }
        }
    }
}
