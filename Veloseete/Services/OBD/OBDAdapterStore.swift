import Foundation

/// An OBD adapter the user has added. The id is the Bluetooth peripheral identifier, which iOS keeps
/// stable for a given adapter on this phone.
struct PairedOBDAdapter: Codable, Identifiable, Equatable {
    var id: UUID
    /// Name the adapter advertises (often just "OBDII" or a model number).
    var advertisedName: String
    /// Name the user gave it, if any.
    var customName: String?
    /// Garage car this adapter lives in. Nil = not linked yet.
    var vehicleId: String?
    var pairedAt: Date
    var lastConnectedAt: Date?
    /// Readings the last check got a real answer for.
    var supported: [OBDReading]
    /// Readings the last check asked for and the car didn't answer.
    var unsupported: [OBDReading]
    var lastCheckedAt: Date?

    var displayName: String {
        let custom = customName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return custom.isEmpty ? advertisedName : custom
    }
}

/// Local list of adapters (they're physical things attached to this phone, so not synced).
@MainActor
final class OBDAdapterStore: ObservableObject {
    static let shared = OBDAdapterStore()

    @Published private(set) var adapters: [PairedOBDAdapter]

    private let defaults: UserDefaults
    private let key = "veloseete.obd.adapters"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode([PairedOBDAdapter].self, from: data) {
            adapters = decoded
        } else {
            adapters = []
        }
    }

    func adapter(id: UUID) -> PairedOBDAdapter? {
        adapters.first { $0.id == id }
    }

    /// Adds the adapter, or refreshes its advertised name when it's already known.
    @discardableResult
    func add(id: UUID, advertisedName: String, now: Date = Date()) -> PairedOBDAdapter {
        if let index = adapters.firstIndex(where: { $0.id == id }) {
            adapters[index].advertisedName = advertisedName
            persist()
            return adapters[index]
        }
        let adapter = PairedOBDAdapter(
            id: id,
            advertisedName: advertisedName,
            customName: nil,
            vehicleId: nil,
            pairedAt: now,
            lastConnectedAt: nil,
            supported: [],
            unsupported: [],
            lastCheckedAt: nil
        )
        adapters.append(adapter)
        persist()
        return adapter
    }

    func update(id: UUID, _ change: (inout PairedOBDAdapter) -> Void) {
        guard let index = adapters.firstIndex(where: { $0.id == id }) else { return }
        change(&adapters[index])
        persist()
    }

    func remove(id: UUID) {
        adapters.removeAll { $0.id == id }
        OBDHistoryStore.shared.removeAll(adapter: id)
        persist()
    }

    func removeAll() {
        adapters = []
        defaults.removeObject(forKey: key)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(adapters) {
            defaults.set(data, forKey: key)
        }
    }
}


// MARK: - Reading history

struct OBDSample: Codable, Equatable {
    var at: Date
    var value: Double
}

/// Every value a check got from the car, kept per adapter so trends survive disconnects and relaunches.
@MainActor
final class OBDHistoryStore: ObservableObject {
    static let shared = OBDHistoryStore()

    /// adapter id → reading raw value → samples, oldest first.
    @Published private(set) var samples: [String: [String: [OBDSample]]] = [:]

    private let url: URL
    private let cap = 500

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent("obd-history.json")
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([String: [String: [OBDSample]]].self, from: data) {
            samples = decoded
        }
    }

    func history(adapter: UUID, reading: OBDReading) -> [OBDSample] {
        samples[adapter.uuidString]?[reading.rawValue] ?? []
    }

    func latest(adapter: UUID, reading: OBDReading) -> OBDSample? {
        history(adapter: adapter, reading: reading).last
    }

    func record(adapter: UUID, reading: OBDReading, value: Double, at: Date = Date()) {
        var list = samples[adapter.uuidString]?[reading.rawValue] ?? []
        list.append(OBDSample(at: at, value: value))
        if list.count > cap { list.removeFirst(list.count - cap) }
        samples[adapter.uuidString, default: [:]][reading.rawValue] = list
        if let data = try? JSONEncoder().encode(samples) { try? data.write(to: url, options: .atomic) }
    }

    func removeAll(adapter: UUID) {
        samples[adapter.uuidString] = nil
        if let data = try? JSONEncoder().encode(samples) { try? data.write(to: url, options: .atomic) }
    }
}
