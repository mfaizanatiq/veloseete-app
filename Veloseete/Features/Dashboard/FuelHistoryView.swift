import SwiftUI

/// Full fill history for the current vehicle, grouped by month with per-month
/// spend / volume / distance subtotals. Rows open the fill detail sheet.
struct FuelHistoryView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedLog: FuelLog?

    private var vehicle: Vehicle? { store.currentVehicle }

    private var volumeUnit: String {
        vehicle?.fuelVolumeUnit ?? VolumeFormat.liters
    }

    private struct MonthGroup: Identifiable {
        let id: String
        let title: String
        let logs: [FuelLog]
        let spend: Double
        let volume: Double
        let distance: Double
    }

    private var drivenKmByFillId: [String: Double] {
        FillIntervalDistance.drivenKmByFillId(logs: store.fuelLogsForCurrentVehicle)
    }

    private var groups: [MonthGroup] {
        let logs = store.fuelLogsForCurrentVehicle.sorted { $0.timestamp > $1.timestamp }
        guard !logs.isEmpty else { return [] }

        let distanceByLogId = drivenKmByFillId

        let calendar = Calendar.current
        var ordered: [String] = []
        var bucket: [String: [FuelLog]] = [:]
        for log in logs {
            let comps = calendar.dateComponents([.year, .month], from: log.timestamp)
            let key = "\(comps.year ?? 0)-\(comps.month ?? 0)"
            if bucket[key] == nil { ordered.append(key) }
            bucket[key, default: []].append(log)
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"

        return ordered.compactMap { key in
            guard let monthLogs = bucket[key], let first = monthLogs.first else { return nil }
            return MonthGroup(
                id: key,
                title: formatter.string(from: first.timestamp),
                logs: monthLogs,
                spend: monthLogs.reduce(0) { $0 + $1.totalCost },
                volume: monthLogs.reduce(0) { $0 + $1.fuelVolume },
                distance: monthLogs.reduce(0) { $0 + (distanceByLogId[$1.id] ?? 0) }
            )
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: VS.Spacing.lg) {
                    if groups.isEmpty {
                        Text(TrackyVoice.Soft.emptyHistory)
                            .font(VS.TextStyle.callout())
                            .foregroundStyle(VS.Color.textTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                    } else {
                        lifetimeStrip

                        ForEach(groups) { group in
                            monthSection(group)
                        }
                    }
                }
                .padding(.horizontal, VS.Spacing.pageInset)
                .padding(.top, VS.Spacing.sm)
                .padding(.bottom, VS.Spacing.module)
            }
            .veloseetePage()
            .navigationTitle(TrackyVoice.Soft.fillHistory)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ModalCloseButton { dismiss() }
                }
            }
            .sheet(item: $selectedLog) { log in
                FillDetailSheet(log: log)
            }
        }
        .presentationDetents([.large])
        .veloseeteSheet()
    }

    private var lifetimeStrip: some View {
        let logs = store.fuelLogsForCurrentVehicle
        let spend = logs.reduce(0) { $0 + $1.totalCost }
        let volume = logs.reduce(0) { $0 + $1.fuelVolume }
        let currency = vehicle?.currency ?? "QAR"

        return HStack(spacing: 0) {
            lifetimeStat(value: "\(logs.count)", label: "Fills")
            statDivider
            lifetimeStat(value: CurrencyFormat.format(spend, currency: currency), label: "Total spend")
            statDivider
            lifetimeStat(value: VolumeFormat.format(volume, unit: volumeUnit, decimals: 0), label: "Fuel")
        }
        .padding(.vertical, VS.Spacing.row)
        .glassCard()
    }

    private var statDivider: some View {
        Rectangle()
            .fill(VS.Color.divider)
            .frame(width: 1, height: 30)
    }

    private func lifetimeStat(value: String, label: String) -> some View {
        VStack(spacing: VS.Spacing.xxs) {
            Text(value)
                .font(VS.TextStyle.headline())
                .foregroundStyle(VS.Color.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label.uppercased())
                .font(VS.TextStyle.caption2(.medium))
                .foregroundStyle(VS.Color.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }

    private func monthSection(_ group: MonthGroup) -> some View {
        VStack(alignment: .leading, spacing: VS.Spacing.snug) {
            VStack(alignment: .leading, spacing: 3) {
                Text(group.title)
                    .font(VS.TextStyle.headline())
                    .foregroundStyle(VS.Color.textPrimary)
                Text(monthSubtotal(group))
                    .font(VS.TextStyle.caption())
                    .foregroundStyle(VS.Color.textTertiary)
            }

            VStack(spacing: 0) {
                ForEach(group.logs) { log in
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        selectedLog = log
                    } label: {
                        HStack(spacing: VS.Spacing.snug) {
                            RefuelRowView(
                                log: log,
                                distanceUnit: store.defaultDistanceUnit,
                                volumeUnit: volumeUnit,
                                drivenKm: drivenKmByFillId[log.id]
                            )
                            Image(systemName: "chevron.right")
                                .font(VS.TextStyle.Symbol.caption(.semibold))
                                .foregroundStyle(VS.Color.textTertiary)
                        }
                    }
                    .buttonStyle(.plain)

                    if log.id != group.logs.last?.id {
                        Divider().overlay(VS.Color.divider)
                    }
                }
            }
            .padding(VS.Spacing.md)
            .glassCard()
        }
    }

    private func monthSubtotal(_ group: MonthGroup) -> String {
        let currency = vehicle?.currency ?? group.logs.first?.currency ?? "QAR"
        var parts = [
            CurrencyFormat.format(group.spend, currency: currency),
            VolumeFormat.format(group.volume, unit: volumeUnit)
        ]
        if group.distance > 0 {
            parts.append(DistanceFormat.formatDistance(group.distance, unit: store.defaultDistanceUnit))
        }
        return parts.joined(separator: " · ")
    }
}
