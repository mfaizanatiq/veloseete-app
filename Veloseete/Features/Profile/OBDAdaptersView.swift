import Charts
import CoreBluetooth
import SwiftUI

/// Profile → OBD adapters: add a Bluetooth adapter, link it to a car, check what the car reports.
struct OBDAdaptersView: View {
    @EnvironmentObject private var store: DataStore
    @ObservedObject private var adapters = OBDAdapterStore.shared
    @ObservedObject private var obd = OBDService.shared

    @State private var showScan = false
    @State private var openId: UUID?

    var body: some View {
        List {
            Section {
                if adapters.adapters.isEmpty {
                    VStack(alignment: .leading, spacing: VS.Spacing.tight) {
                        Text("No adapters yet")
                            .foregroundStyle(VS.Color.textPrimary)
                        Text("Plug an OBD-II Bluetooth LE adapter into your car, then add it here. Veloseete asks the car what it reports — fuel level, speed, odometer — so you can see what's possible.")
                            .font(VS.TextStyle.caption2())
                            .foregroundStyle(VS.Color.textTertiary)
                    }
                    .padding(.vertical, VS.Spacing.xxs)
                } else {
                    ForEach(adapters.adapters) { adapter in
                        Button { openId = adapter.id } label: { row(adapter) }
                    }
                }
            } header: {
                Text("Your adapters")
            }
            .listRowBackground(VS.Color.bgSecondary)

            Section {
                Button {
                    obd.startScan()
                    showScan = true
                } label: {
                    Label {
                        Text("Add an adapter").foregroundStyle(VS.Color.textPrimary)
                    } icon: {
                        VSIcon(icon: .plusCircle, size: 20, weight: .regular, tint: VS.Color.accentInk)
                    }
                }
            } footer: {
                Text("Works with Bluetooth LE adapters. Older Bluetooth Classic adapters can't connect to an iPhone.")
                    .font(VS.TextStyle.caption2())
            }
            .listRowBackground(VS.Color.bgSecondary)
        }
        .scrollContentBackground(.hidden)
        .background(VS.Color.bgPrimary)
        .navigationTitle("OBD adapters")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $openId) { id in
            OBDAdapterDetailView(adapterId: id)
        }
        .sheet(isPresented: $showScan, onDismiss: { obd.stopScan() }) {
            OBDScanView { id in
                showScan = false
                // Let the sheet close before pushing, or the push is swallowed.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { openId = id }
            }
        }
    }

    private func row(_ adapter: PairedOBDAdapter) -> some View {
        let isActive = obd.activeId == adapter.id
        return Label {
            VStack(alignment: .leading, spacing: 3) {
                Text(adapter.displayName).foregroundStyle(VS.Color.textPrimary)
                Text(subtitle(adapter, isActive: isActive))
                    .font(VS.TextStyle.caption2())
                    .foregroundStyle(isActive && obd.link == .ready ? VS.Color.success : VS.Color.textTertiary)
            }
        } icon: {
            VSIcon(icon: .gauge, size: 20, weight: .regular, tint: VS.Color.accentInk)
        }
    }

    private func subtitle(_ adapter: PairedOBDAdapter, isActive: Bool) -> String {
        if isActive {
            switch obd.link {
            case .ready: return "Connected"
            case .connecting, .initializing: return "Connecting…"
            case .failed(let message): return message
            case .disconnected: break
            }
        }
        var parts: [String] = []
        if let car = store.vehicles.first(where: { $0.id == adapter.vehicleId }) {
            parts.append(car.nickname)
        } else {
            parts.append("Not linked to a car")
        }
        if adapter.lastCheckedAt != nil {
            parts.append("\(adapter.supported.count) of \(OBDReading.allCases.count) readings")
        } else {
            parts.append("Not checked yet")
        }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Scan

private struct OBDScanView: View {
    @ObservedObject private var obd = OBDService.shared
    @Environment(\.dismiss) private var dismiss
    let onChosen: (UUID) -> Void

    var body: some View {
        NavigationStack {
            List {
                switch obd.bluetooth {
                case .unauthorized:
                    message("Bluetooth is off for Veloseete.", detail: "Allow Bluetooth in Settings to find your adapter.", showsSettings: true)
                case .poweredOff:
                    message("Bluetooth is off.", detail: "Turn Bluetooth on to find your adapter.")
                case .unsupported:
                    message("Bluetooth isn't available on this device.", detail: nil)
                case .unknown, .ready:
                    Section {
                        if obd.discovered.isEmpty {
                            HStack(spacing: VS.Spacing.snug) {
                                ProgressView()
                                Text(obd.isScanning ? "Looking for adapters nearby…" : "Nothing found.")
                                    .foregroundStyle(VS.Color.textSecondary)
                            }
                        }
                        ForEach(obd.discovered) { device in
                            Button {
                                obd.stopScan()
                                obd.connect(id: device.id, advertisedName: device.name)
                                onChosen(device.id)
                            } label: {
                                HStack {
                                    Text(device.name).foregroundStyle(VS.Color.textPrimary)
                                    Spacer()
                                    Text(signal(device.rssi))
                                        .font(VS.TextStyle.caption2())
                                        .foregroundStyle(VS.Color.textTertiary)
                                }
                            }
                        }
                    } header: {
                        Text("Nearby devices")
                    } footer: {
                        Text("Plug the adapter into the car and switch the ignition on. Adapters usually show up as OBDII, a model name, or a brand like KONNWEI.")
                            .font(VS.TextStyle.caption2())
                    }
                    .listRowBackground(VS.Color.bgSecondary)

                    if !obd.isScanning {
                        Section {
                            Button("Scan again") { obd.startScan() }
                        }
                        .listRowBackground(VS.Color.bgSecondary)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(VS.Color.bgPrimary)
            .navigationTitle("Add an adapter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .veloseeteSheet()
    }

    @ViewBuilder
    private func message(_ title: String, detail: String?, showsSettings: Bool = false) -> some View {
        Section {
            VStack(alignment: .leading, spacing: VS.Spacing.tight) {
                Text(title).foregroundStyle(VS.Color.textPrimary)
                if let detail {
                    Text(detail).font(VS.TextStyle.caption2()).foregroundStyle(VS.Color.textTertiary)
                }
                if showsSettings, let url = URL(string: UIApplication.openSettingsURLString) {
                    Link("Open Settings", destination: url)
                }
            }
        }
        .listRowBackground(VS.Color.bgSecondary)
    }

    private func signal(_ rssi: Int) -> String {
        switch rssi {
        case (-60)...: "Very close"
        case (-75)...: "Near"
        default: "Far"
        }
    }
}

// MARK: - Detail

struct OBDAdapterDetailView: View {
    let adapterId: UUID

    @EnvironmentObject private var store: DataStore
    @ObservedObject private var adapters = OBDAdapterStore.shared
    @ObservedObject private var obd = OBDService.shared
    @ObservedObject private var history = OBDHistoryStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var nameDraft = ""
    @State private var confirmForget = false

    private var adapter: PairedOBDAdapter? { adapters.adapter(id: adapterId) }
    private var isActive: Bool { obd.activeId == adapterId }

    var body: some View {
        List {
            if let adapter {
                Section("Adapter") {
                    TextField("Name", text: $nameDraft, prompt: Text(adapter.advertisedName))
                        .onSubmit { saveName() }
                        .submitLabel(.done)
                    Picker("Car", selection: vehicleBinding(adapter)) {
                        Text("Not linked").tag(String?.none)
                        ForEach(store.vehicles) { vehicle in
                            Text(vehicle.nickname).tag(Optional(vehicle.id))
                        }
                    }
                    LabeledContent("Status", value: statusText)
                    if let last = adapter.lastConnectedAt {
                        LabeledContent("Last connected", value: last.formatted(date: .abbreviated, time: .shortened))
                    }
                }
                .listRowBackground(VS.Color.bgSecondary)

                Section {
                    if isActive, obd.link == .ready || obd.link == .initializing {
                        Button("Disconnect") { obd.disconnect() }
                    } else {
                        Button(isActive && obd.link == .connecting ? "Connecting…" : "Connect") {
                            obd.connect(id: adapterId, advertisedName: adapter.advertisedName)
                        }
                        .disabled(isActive && obd.link == .connecting)
                    }
                    if isActive, obd.link == .ready {
                        Button {
                            Task { await obd.runCheck() }
                        } label: {
                            HStack {
                                Text(obd.isChecking ? "Checking your car…" : "Check what my car reports")
                                if obd.isChecking { Spacer(); ProgressView() }
                            }
                        }
                        .disabled(obd.isChecking)
                    }
                } footer: {
                    Text("Keep the ignition on while checking. This only reads from the car; it never changes anything.")
                        .font(VS.TextStyle.caption2())
                }
                .listRowBackground(VS.Color.bgSecondary)

                Section {
                    ForEach(OBDReading.allCases) { reading in
                        NavigationLink {
                            OBDReadingDetailView(adapterId: adapterId, reading: reading)
                        } label: {
                            readingRow(reading, adapter: adapter)
                        }
                    }
                    if let volts = obd.adapterVoltage, isActive {
                        LabeledContent("Adapter voltage", value: String(format: "%.1f V", volts))
                    }
                } header: {
                    Text("What your car reports")
                } footer: {
                    if adapter.lastCheckedAt == nil {
                        Text("Not checked yet. Connect and run the check to find out.")
                            .font(VS.TextStyle.caption2())
                    } else if let at = adapter.lastCheckedAt {
                        Text("Last checked \(at.formatted(date: .abbreviated, time: .shortened)).")
                            .font(VS.TextStyle.caption2())
                    }
                }
                .listRowBackground(VS.Color.bgSecondary)

                Section {
                    Button("Remove adapter", role: .destructive) { confirmForget = true }
                }
                .listRowBackground(VS.Color.bgSecondary)
            } else {
                Text("This adapter was removed.").foregroundStyle(VS.Color.textSecondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(VS.Color.bgPrimary)
        .navigationTitle(adapter?.displayName ?? "Adapter")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            nameDraft = adapter?.customName ?? ""
            // One car in the garage: no need to ask which.
            if adapter?.vehicleId == nil, store.vehicles.count == 1, let only = store.vehicles.first {
                adapters.update(id: adapterId) { $0.vehicleId = only.id }
            }
        }
        .onDisappear { saveName() }
        .confirmationDialog("Remove this adapter?", isPresented: $confirmForget, titleVisibility: .visible) {
            Button("Remove adapter", role: .destructive) {
                obd.forget(id: adapterId)
                dismiss()
            }
        } message: {
            Text("It stays plugged in; Veloseete just forgets it. You can add it again any time.")
        }
    }

    private var statusText: String {
        guard isActive else { return "Not connected" }
        switch obd.link {
        case .ready: return "Connected"
        case .connecting: return "Connecting…"
        case .initializing: return "Starting up…"
        case .failed(let message): return message
        case .disconnected: return "Not connected"
        }
    }

    private func saveName() {
        let trimmed = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        adapters.update(id: adapterId) { $0.customName = trimmed.isEmpty ? nil : trimmed }
    }

    private func vehicleBinding(_ adapter: PairedOBDAdapter) -> Binding<String?> {
        Binding(
            get: { adapter.vehicleId },
            set: { new in adapters.update(id: adapterId) { $0.vehicleId = new } }
        )
    }

    /// Live value if the car just answered, otherwise the last one we stored.
    private func currentValue(_ reading: OBDReading) -> (value: Double, live: Bool, at: Date?)? {
        if isActive, case .value(let v) = obd.results[reading] { return (v, true, Date()) }
        if let last = history.latest(adapter: adapterId, reading: reading) { return (last.value, false, last.at) }
        return nil
    }

    @ViewBuilder
    private func readingRow(_ reading: OBDReading, adapter: PairedOBDAdapter) -> some View {
        let current = currentValue(reading)
        let health = current.map { OBDHealth.assess(reading, value: $0.value) }
        let points = history.history(adapter: adapterId, reading: reading)
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(reading.title).foregroundStyle(VS.Color.textPrimary)
                Spacer()
                if let current {
                    Text(OBDFormat.value(reading, current.value))
                        .foregroundStyle(health.map(OBDFormat.color) ?? VS.Color.textPrimary)
                        .fontWeight(.semibold)
                } else {
                    Text(readingText(reading, adapter: adapter))
                        .foregroundStyle(readingColor(reading, adapter: adapter))
                }
            }
            if let health, let current {
                Text("\(OBDFormat.label(health.level)) · \(health.note)")
                    .font(VS.TextStyle.caption2())
                    .foregroundStyle(OBDFormat.color(health))
                if !current.live, let at = current.at {
                    Text("Last read \(at.formatted(date: .abbreviated, time: .shortened))")
                        .font(VS.TextStyle.caption2())
                        .foregroundStyle(VS.Color.textTertiary)
                }
            } else if adapter.unsupported.contains(reading) || obd.results[reading] == .notAnswered {
                Text(reading.silentHint)
                    .font(VS.TextStyle.caption2())
                    .foregroundStyle(VS.Color.textTertiary)
            }
            if points.count > 1 {
                OBDSparkline(points: points)
                    .frame(height: 28)
            }
        }
        .padding(.vertical, 2)
    }

    private func readingText(_ reading: OBDReading, adapter: PairedOBDAdapter) -> String {
        if isActive, let live = obd.results[reading] {
            switch live {
            case .value(let value):
                let digits = reading == .odometer ? 0 : 1
                return String(format: "%.\(digits)f %@", value, reading.unit)
            case .notAnswered: return "Not reported"
            case .failed(let message): return message
            }
        }
        if adapter.supported.contains(reading) { return "Reported" }
        if adapter.unsupported.contains(reading) { return "Not reported" }
        return "—"
    }

    private func readingColor(_ reading: OBDReading, adapter: PairedOBDAdapter) -> Color {
        if isActive, case .value = obd.results[reading] { return VS.Color.success }
        if adapter.supported.contains(reading) { return VS.Color.success }
        return VS.Color.textTertiary
    }
}


// MARK: - Formatting and trend

enum OBDFormat {
    static func value(_ reading: OBDReading, _ v: Double) -> String {
        String(format: "%.\(reading == .odometer ? 0 : 1)f %@", v, reading.unit)
    }
    static func label(_ level: OBDHealth.Level) -> String {
        switch level { case .good: "Good"; case .watch: "Watch"; case .bad: "Bad"; case .info: "Info" }
    }
    static func color(_ health: OBDHealth) -> Color {
        switch health.level {
        case .good: VS.Color.success
        case .watch: VS.Color.warning
        case .bad: VS.Color.error
        case .info: VS.Color.textSecondary
        }
    }
}

private struct OBDSparkline: View {
    let points: [OBDSample]
    var body: some View {
        Chart(Array(points.enumerated()), id: \.offset) { _, p in
            LineMark(x: .value("Time", p.at), y: .value("Value", p.value))
                .foregroundStyle(VS.Color.accentInk)
                .interpolationMethod(.monotone)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: .automatic(includesZero: false))
    }
}

/// Full detail for one reading: current verdict, trend chart, min/avg/max, and every stored sample.
struct OBDReadingDetailView: View {
    let adapterId: UUID
    let reading: OBDReading

    @ObservedObject private var history = OBDHistoryStore.shared
    @ObservedObject private var obd = OBDService.shared

    private var points: [OBDSample] { history.history(adapter: adapterId, reading: reading) }

    var body: some View {
        List {
            if let last = points.last {
                let health = OBDHealth.assess(reading, value: last.value)
                Section("Now") {
                    LabeledContent("Latest", value: OBDFormat.value(reading, last.value))
                    LabeledContent("Status") {
                        Text(OBDFormat.label(health.level)).foregroundStyle(OBDFormat.color(health))
                    }
                    Text(health.note).font(VS.TextStyle.caption2()).foregroundStyle(VS.Color.textSecondary)
                    LabeledContent("Read", value: last.at.formatted(date: .abbreviated, time: .shortened))
                }
                .listRowBackground(VS.Color.bgSecondary)

                Section("Trend") {
                    Chart(Array(points.enumerated()), id: \.offset) { _, p in
                        LineMark(x: .value("Time", p.at), y: .value(reading.unit, p.value))
                            .foregroundStyle(VS.Color.accentInk)
                        PointMark(x: .value("Time", p.at), y: .value(reading.unit, p.value))
                            .foregroundStyle(VS.Color.accentInk)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 180)
                    if let lo = points.map(\.value).min(), let hi = points.map(\.value).max() {
                        let avg = points.map(\.value).reduce(0, +) / Double(points.count)
                        LabeledContent("Lowest", value: OBDFormat.value(reading, lo))
                        LabeledContent("Average", value: OBDFormat.value(reading, avg))
                        LabeledContent("Highest", value: OBDFormat.value(reading, hi))
                    }
                    LabeledContent("Readings stored", value: "\(points.count)")
                }
                .listRowBackground(VS.Color.bgSecondary)

                Section("History") {
                    ForEach(Array(points.reversed().prefix(100).enumerated()), id: \.offset) { _, p in
                        LabeledContent(p.at.formatted(date: .abbreviated, time: .shortened), value: OBDFormat.value(reading, p.value))
                    }
                }
                .listRowBackground(VS.Color.bgSecondary)
            } else {
                Section {
                    Text("No readings stored yet.").foregroundStyle(VS.Color.textPrimary)
                    Text(reading.silentHint).font(VS.TextStyle.caption2()).foregroundStyle(VS.Color.textTertiary)
                }
                .listRowBackground(VS.Color.bgSecondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(VS.Color.bgPrimary)
        .navigationTitle(reading.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
