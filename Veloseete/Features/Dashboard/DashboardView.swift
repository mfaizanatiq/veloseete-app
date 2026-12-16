import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var avatarStore: ProfileAvatarStore
    @ObservedObject private var efficiencyUnit = EfficiencyUnitStore.shared
    var onProfile: () -> Void

    @State private var showRefuel = false
    @State private var showHistory = false
    @State private var selectedLog: FuelLog?

    private var vehicle: Vehicle? { store.currentVehicle }

    private var metrics: EfficiencyMetrics? {
        guard let vehicle else { return nil }
        return MetricsCalculator.compute(vehicle: vehicle, logs: store.fuelLogs)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VS.Spacing.floatStack) {
                topBar

                if !store.loadWarnings.isEmpty {
                    Text(store.loadWarnings.joined(separator: "\n"))
                        .font(VS.TextStyle.caption())
                        .foregroundStyle(VS.Color.warningInk)
                        .padding(VS.Spacing.row)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(elevated: true)
                }

                if let vehicle, let metrics {
                    // Phone: one column. Wide (Duo unfolded): car + actions left, fills right.
                    AdaptiveColumns(leadingTitle: "Overview") {
                    HeroCard(
                        vehicle: vehicle,
                        efficiency: metrics.current,
                        manufacturerStandard: store.manufacturerStandard,
                        refuelCount: metrics.efficiencySampleCount,
                        distanceUnit: store.defaultDistanceUnit,
                        efficiencyUnit: efficiencyUnit.unit,
                        estimate: metrics.estimate
                    )

                    PrimaryCTAButton {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        showRefuel = true
                    }

                    MetricsRow(
                        metrics: metrics,
                        currency: vehicle.currency,
                        unit: store.defaultDistanceUnit,
                        efficiencyUnit: efficiencyUnit.unit
                    )
                    } trailing: {
                        recentSection(metrics.recentLogs)
                    }
                } else {
                    ProgressView().tint(VS.Color.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 80)
                }
            }
            .padding(.horizontal, VS.Spacing.pageInset)
            .padding(.bottom, 110)
            .tracksBottomNavScroll()
        }
        .veloseetePage()
        .refreshable {
            if let uid = AuthService.shared.userId {
                await store.loadAll(userId: uid)
            }
        }
        .sheet(isPresented: $showRefuel) {
            if let vehicle {
                RefuelSheetView(vehicleId: vehicle.id)
            }
        }
        .sheet(isPresented: $showHistory) {
            FuelHistoryView()
        }
        .sheet(item: $selectedLog) { log in
            FillDetailSheet(log: log)
        }
    }

    private var topBar: some View {
        let fills = store.fuelLogsForCurrentVehicle.count
        return MainTabHeader(
            "Fuels",
            // The facts the old cloud pill carried, where the eye already reads.
            subtitle: vehicle.map { "\($0.nickname) · \(fills) fill\(fills == 1 ? "" : "s")" } ?? "Fill & spend",
            onProfile: onProfile
        )
    }

    private func recentSection(_ logs: [FuelLog]) -> some View {
        let drivenById = FillIntervalDistance.drivenKmByFillId(logs: store.fuelLogsForCurrentVehicle)
        return VStack(alignment: .leading, spacing: VS.Spacing.stack) {
            HStack(alignment: .firstTextBaseline) {
                VSSectionHeader(title: TrackyVoice.Soft.recentFills)
                Spacer(minLength: 8)
                if !logs.isEmpty {
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        showHistory = true
                    } label: {
                        HStack(spacing: VS.Spacing.xxs) {
                            Text(TrackyVoice.Soft.seeAllFills)
                                .font(VS.TextStyle.footnote(.semibold))
                            Image(systemName: "chevron.right")
                                .font(VS.TextStyle.Symbol.mini(.bold))
                        }
                        .foregroundStyle(VS.Color.accentInk)
                    }
                    .buttonStyle(.plain)
                }
            }

            if logs.isEmpty {
                VStack(spacing: VS.Spacing.row) {
                    FluentEmojiView(emoji: "⛽", size: 48)
                    Text(TrackyVoice.Soft.emptyFuelsTitle)
                        .font(VS.TextStyle.headline(.semibold))
                        .foregroundStyle(VS.Color.textPrimary)
                    Text(TrackyVoice.Soft.emptyFuelsBody)
                        .font(VS.TextStyle.footnote())
                        .foregroundStyle(VS.Color.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(VS.Spacing.card)
                .glassCard(elevated: true)
            } else {
                VStack(spacing: 0) {
                    ForEach(logs) { log in
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            selectedLog = log
                        } label: {
                            HStack(spacing: VS.Spacing.snug) {
                                RefuelRowView(
                                    log: log,
                                    distanceUnit: store.defaultDistanceUnit,
                                    volumeUnit: vehicle?.fuelVolumeUnit ?? VolumeFormat.liters,
                                    drivenKm: drivenById[log.id]
                                )
                                Image(systemName: "chevron.right")
                                    .font(VS.TextStyle.Symbol.caption(.semibold))
                                    .foregroundStyle(VS.Color.textTertiary)
                            }
                        }
                        .buttonStyle(.plain)

                        if log.id != logs.last?.id {
                            Divider().overlay(VS.Color.divider)
                        }
                    }
                }
                .padding(VS.Spacing.card)
                .glassCard(elevated: true)
            }
        }
    }
}

struct HeroCard: View {
    let vehicle: Vehicle
    let efficiency: Double?
    let manufacturerStandard: Double?
    let refuelCount: Int
    let distanceUnit: String
    var efficiencyUnit: EfficiencyUnit = .litersPer100km
    /// Present when the number is a fill-to-fill estimate, not a measured tank.
    var estimate: FillSpanEstimate? = nil

    private var status: (text: String, tone: EfficiencyVibe.Tone) {
        DashboardCopy.status(
            efficiency: efficiency,
            standard: manufacturerStandard,
            sampleCount: refuelCount,
            isEstimate: estimate != nil
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: VS.Spacing.stack) {
            HStack {
                Text(estimate != nil ? "Estimated economy" : refuelCount == 0 ? "Fuel economy" : refuelCount == 1 ? "Last tank" : "Last \(min(3, refuelCount)) tanks")
                    .font(VS.TextStyle.headline())
                    .foregroundStyle(VS.Color.textSecondary)
                Spacer()
                EfficiencyUnitToggle(compact: true)
            }

            VStack(alignment: .leading, spacing: VS.Spacing.tight) {
                HStack(alignment: .firstTextBaseline, spacing: VS.Spacing.xs) {
                    Text((estimate != nil ? "~" : "") + EfficiencyFormat.displayNumber(efficiency, unit: efficiencyUnit))
                        .font(VS.TextStyle.display())
                        .foregroundStyle(VS.Color.textPrimary)
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.25), value: efficiencyUnit)
                    Text(efficiencyUnit.fullLabel)
                        .font(VS.TextStyle.title3())
                        .foregroundStyle(VS.Color.textPrimary.opacity(0.65))
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(
                    efficiency.map {
                        "\(EfficiencyFormat.format($0, unit: efficiencyUnit)). \(efficiencyUnit.accessibilityLabel)"
                    } ?? "Efficiency unavailable"
                )

                Text(status.text)
                    .font(VS.TextStyle.callout(.medium))
                    .foregroundStyle(VS.Color.textPrimary.opacity(0.75))
            }


            if let efficiency, estimate == nil, let manufacturerStandard, manufacturerStandard > 0 {
                brochureGauge(currentL100: efficiency, standardL100: manufacturerStandard)
            } else if efficiency == nil {
                Text(TrackyVoice.Soft.fuelsHeroHint)
                    .font(VS.TextStyle.footnote())
                    .foregroundStyle(VS.Color.textPrimary.opacity(0.6))
            }

            if let estimate {
                Text("\(estimate.fills) fills · \(DistanceFormat.formatOdometer(estimate.distanceKm, unit: distanceUnit))")
                    .font(VS.TextStyle.footnote())
                    .foregroundStyle(VS.Color.textSecondary)
            }
        }
        .padding(VS.Spacing.card)
        .background(VS.Color.surface, in: RoundedRectangle(cornerRadius: VS.Radius.card, style: .continuous))
    }

    /// Geometry stays in L/100km (lower = better = left of brochure tick).
    /// Labels convert when the user prefers km/L.
    private func brochureGauge(currentL100: Double, standardL100: Double) -> some View {
        let lower = standardL100 * 0.6
        let upper = standardL100 * 1.4
        let clamped = min(max(currentL100, lower), upper)
        let fraction = (clamped - lower) / (upper - lower)
        let better = EfficiencyFormat.isBetterThanSpec(currentL100: currentL100, standardL100: standardL100)
        let youLabel = EfficiencyFormat.displayNumber(currentL100, unit: efficiencyUnit)
        let brochureLabel = EfficiencyFormat.displayNumber(standardL100, unit: efficiencyUnit)

        return VStack(alignment: .leading, spacing: VS.Spacing.xs) {
            GeometryReader { geo in
                let width = geo.size.width
                let markerX = width * fraction
                let specX = width * 0.5

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(VS.Color.textPrimary.opacity(0.18))
                        .frame(height: 10)

                    Capsule()
                        .fill(VS.Color.textPrimary.opacity(better ? 0.9 : 0.55))
                        .frame(width: max(abs(markerX - specX), 8), height: 10)
                        .offset(x: min(markerX, specX))

                    Rectangle()
                        .fill(VS.Color.textPrimary.opacity(0.55))
                        .frame(width: 2, height: 16)
                        .offset(x: specX - 1)

                    Circle()
                        .fill(VS.Color.accentInk)
                        .frame(width: 14, height: 14)
                        .offset(x: min(max(markerX - 7, 0), width - 14))
                }
                .frame(height: 16)
            }
            .frame(height: 16)
            .accessibilityLabel(
                better
                    ? "Efficiency better than brochure"
                    : "Efficiency thirstier than brochure"
            )

            HStack {
                Text("● You \(youLabel)")
                    .font(VS.TextStyle.caption2(.semibold))
                    .foregroundStyle(VS.Color.textPrimary)
                Spacer()
                Text("│ Brochure \(brochureLabel)")
                    .font(VS.TextStyle.caption2(.medium))
                    .foregroundStyle(VS.Color.textPrimary.opacity(0.55))
            }
        }
    }

}

struct MetricsRow: View {
    let metrics: EfficiencyMetrics
    let currency: String
    let unit: String
    var efficiencyUnit: EfficiencyUnit = .litersPer100km

    var body: some View {
        HStack(spacing: VS.Spacing.gutter) {
            bentoCard(
                value: CurrencyFormat.format(metrics.monthlySpend, currency: currency),
                label: "Spent this month",
                icon: .gasPump
            )
            bentoCard(
                value: metrics.tankChangePercent.map { String(format: "%+.1f%%", $0) }
                    ?? "\(metrics.refuelCount)",
                label: metrics.tankChangePercent == nil ? "Fills this month" : "Fuel use vs prior tank",
                icon: .gauge
            )
        }
    }

    private func bentoCard(value: String, label: String, icon: VSIconName) -> some View {
        BentoStatTile(value: value, label: label, icon: icon)
    }
}

/// Compact stat tile shared by the Fuels and Service tabs.
struct BentoStatTile: View {
    let value: String
    let label: String
    let icon: VSIconName

    var body: some View {
        VStack(alignment: .leading, spacing: VS.Spacing.snug) {
            HStack {
                Spacer(minLength: 0)
                VSIcon(icon: icon, size: 16, weight: .fill, tint: VS.Color.accentInk)
            }
            Text(value)
                .font(VS.TextStyle.title())
                .foregroundStyle(VS.Color.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            Text(label)
                .font(VS.TextStyle.footnote(.medium))
                .foregroundStyle(VS.Color.textTertiary)
                .lineLimit(2)
        }
        .padding(VS.Spacing.card)
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
        .glassCard(elevated: true)
    }
}

struct RefuelRowView: View {
    let log: FuelLog
    let distanceUnit: String
    var volumeUnit: String = VolumeFormat.liters
    /// Kilometers driven in the interval this fill closes (since previous fill). Nil = first fill / unknown.
    var drivenKm: Double? = nil

    var body: some View {
        HStack(spacing: VS.Spacing.sm) {
            VSIcon(icon: .gasPump, size: 18, weight: .fill, tint: VS.Color.accentInk)
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: VS.Spacing.xxs) {
                Text(log.timestamp.formatted(date: .abbreviated, time: .omitted))
                    .font(VS.TextStyle.subheadline(.semibold))
                    .foregroundStyle(VS.Color.textPrimary)
                Text(subtitle)
                    .font(VS.TextStyle.caption())
                    .foregroundStyle(VS.Color.textTertiary)
                if let station = log.stationName, !station.isEmpty {
                    Text(station)
                        .font(VS.TextStyle.caption2(.medium))
                        .foregroundStyle(VS.Color.accentSecondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            Text(CurrencyFormat.format(log.totalCost, currency: log.currency))
                .font(VS.TextStyle.headline(.semibold))
                .foregroundStyle(VS.Color.textPrimary)
        }
        .padding(.vertical, VS.Spacing.snug)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private var subtitle: String {
        let volume = VolumeFormat.format(log.fuelVolume, unit: volumeUnit)
        if let drivenKm, drivenKm > 0 {
            return "\(volume) · \(DistanceFormat.formatDistance(drivenKm, unit: distanceUnit)) driven"
        }
        return "\(volume) · First fill"
    }

    private var accessibilitySummary: String {
        let cost = CurrencyFormat.format(log.totalCost, currency: log.currency)
        return "\(log.timestamp.formatted(date: .abbreviated, time: .omitted)), \(subtitle), \(cost)"
    }
}

/// Odometer span closed by each fill (previous → this reading). First fill has no entry.
enum FillIntervalDistance {
    static func drivenKmByFillId(logs: [FuelLog]) -> [String: Double] {
        let ascending = logs.sorted { $0.timestamp < $1.timestamp }
        var map: [String: Double] = [:]
        for index in ascending.indices.dropFirst() {
            let delta = ascending[index].odometerReading - ascending[index - 1].odometerReading
            if delta > 0 { map[ascending[index].id] = delta }
        }
        return map
    }
}
