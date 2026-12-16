import CoreBluetooth
import Foundation

private func obdPrint(_ message: String) {
    #if DEBUG
    print("[OBD] \(message)")
    #endif
}

/// Talks to ELM327-style Bluetooth LE adapters: scan, connect, run a check of what the car answers.
/// Created lazily — the Bluetooth permission prompt appears only when the user opens OBD adapters.
@MainActor
final class OBDService: NSObject, ObservableObject {
    static let shared = OBDService()

    enum BluetoothState: Equatable {
        case unknown, unsupported, unauthorized, poweredOff, ready
    }

    enum LinkState: Equatable {
        case disconnected
        case connecting
        case initializing
        case ready
        case failed(String)
    }

    enum CheckResult: Equatable {
        case value(Double)
        case notAnswered
        case failed(String)
    }

    struct Discovered: Identifiable, Equatable {
        let id: UUID
        var name: String
        var rssi: Int
    }

    @Published private(set) var bluetooth: BluetoothState = .unknown
    @Published private(set) var isScanning = false
    @Published private(set) var discovered: [Discovered] = []
    /// Adapter currently connected or being connected, and how far along that is.
    @Published private(set) var activeId: UUID?
    @Published private(set) var link: LinkState = .disconnected
    @Published private(set) var isChecking = false
    @Published private(set) var results: [OBDReading: CheckResult] = [:]
    @Published private(set) var adapterVoltage: Double?

    private var central: CBCentralManager?
    private var peripherals: [UUID: CBPeripheral] = [:]
    private var active: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?
    private var notifyCharacteristic: CBCharacteristic?
    private var pendingServices = 0
    private var buffer = ""
    private var reply: CheckedContinuation<String, Never>?
    private var replyTimeout: Task<Void, Never>?
    private var connectTimeout: Task<Void, Never>?
    private var scanStop: Task<Void, Never>?
    private var wantsScan = false

    private let store = OBDAdapterStore.shared

    // MARK: Bluetooth state

    /// Starts the Bluetooth stack (and, the first time, the permission prompt).
    func prepare() {
        guard central == nil else { return }
        central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: true])
    }

    // MARK: Scan

    func startScan() {
        prepare()
        wantsScan = true
        discovered = []
        beginScanningIfReady()
    }

    func stopScan() {
        wantsScan = false
        scanStop?.cancel()
        central?.stopScan()
        isScanning = false
    }

    private func beginScanningIfReady() {
        guard wantsScan, bluetooth == .ready, let central else { return }
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        isScanning = true
        scanStop?.cancel()
        scanStop = Task { [weak self] in
            try? await Task.sleep(for: .seconds(25))
            guard !Task.isCancelled else { return }
            self?.stopScan()
        }
    }

    // MARK: Connect

    /// Connects to a discovered or saved adapter. A scan result is saved only once it connects.
    func connect(id: UUID, advertisedName: String) {
        prepare()
        disconnect()
        activeId = id
        link = .connecting
        results = [:]
        adapterVoltage = nil

        guard bluetooth == .ready, let central else {
            link = .failed(bluetooth == .poweredOff ? "Bluetooth is off." : "Bluetooth isn't available.")
            return
        }
        let peripheral = peripherals[id] ?? central.retrievePeripherals(withIdentifiers: [id]).first
        guard let peripheral else {
            link = .failed("Adapter not found. Plug it in and scan again.")
            return
        }
        peripherals[id] = peripheral
        active = peripheral
        peripheral.delegate = self
        store.add(id: id, advertisedName: advertisedName)
        central.connect(peripheral, options: nil)
        connectTimeout?.cancel()
        connectTimeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(12))
            guard !Task.isCancelled, let self, self.link == .connecting || self.link == .initializing else { return }
            self.fail("Couldn't connect. Check the adapter is plugged in and the car is on.")
        }
    }

    func disconnect() {
        connectTimeout?.cancel()
        replyTimeout?.cancel()
        finishReply("")
        if let active { central?.cancelPeripheralConnection(active) }
        active = nil
        writeCharacteristic = nil
        notifyCharacteristic = nil
        activeId = nil
        link = .disconnected
        isChecking = false
    }

    func forget(id: UUID) {
        if activeId == id { disconnect() }
        store.remove(id: id)
    }

    private func fail(_ message: String) {
        connectTimeout?.cancel()
        if let active { central?.cancelPeripheralConnection(active) }
        obdPrint("FAIL \(message)")
        link = .failed(message)
        isChecking = false
    }

    // MARK: Check

    /// Asks the car for each reading once and records which ones it answers.
    func runCheck() async {
        guard link == .ready, let id = activeId, !isChecking else { return }
        isChecking = true
        results = [:]
        if let voltage = OBDParse.adapterVoltage(await send("ATRV", timeout: 3)) {
            adapterVoltage = voltage
        }
        for reading in OBDReading.allCases {
            guard link == .ready else { break }
            var text = await send(reading.request, timeout: 6)
            if case .failure(.noData) = OBDParse.reply(text, for: reading), !text.contains("NO DATA") {
                text = await send(reading.request, timeout: 6) // timed out or garbled: one retry
            }
            switch OBDParse.reply(text, for: reading) {
            case .success(let bytes):
                if let value = reading.decode(bytes) {
                    results[reading] = .value(value)
                    OBDHistoryStore.shared.record(adapter: id, reading: reading, value: value)
                } else {
                    results[reading] = .notAnswered
                }
            case .failure(.noData), .failure(.unsupported), .failure(.malformed):
                results[reading] = .notAnswered
            case .failure(.adapterError(let message)):
                results[reading] = .failed(message)
            }
        }
        // Fuel rate rarely comes direct. Estimate it from mass airflow (petrol: 14.7:1, 740 g/L).
        if results[.fuelRate] == .notAnswered, link == .ready {
            let text = await send("0110", timeout: 6)
            if case .success(let b) = OBDParse.replyBytes(text, pid: 0x10, length: 2) {
                let grams = Double(Int(b[0]) << 8 | Int(b[1])) / 100
                let litresPerHour = grams * 3600 / (14.7 * 740)
                results[.fuelRate] = .value(litresPerHour)
                OBDHistoryStore.shared.record(adapter: id, reading: .fuelRate, value: litresPerHour)
            }
        }
        isChecking = false
        let answered = OBDReading.allCases.filter { if case .value = results[$0] { true } else { false } }
        let silent = OBDReading.allCases.filter { results[$0] == .notAnswered }
        store.update(id: id) {
            $0.supported = answered
            $0.unsupported = silent
            $0.lastCheckedAt = Date()
        }
    }

    // MARK: Serial bridge

    private func initialiseAdapter() async {
        link = .initializing
        // Reset, then: no echo, no line feeds, no spaces, automatic protocol.
        _ = await send("ATZ", timeout: 3)
        for command in ["ATE0", "ATL0", "ATS0", "ATH0", "ATSP0"] {
            _ = await send(command, timeout: 2)
        }
        // First real request triggers the adapter's protocol search ("SEARCHING..."), which can take
        // 10 s or more. Do it here so the first reading isn't wrongly reported as silent.
        if link == .initializing { _ = await send("0100", timeout: 20) }
        guard link == .initializing else { return }
        connectTimeout?.cancel()
        link = .ready
        if let id = activeId {
            store.update(id: id) { $0.lastConnectedAt = Date() }
        }
    }

    /// Sends one command and returns everything the adapter said up to its ">" prompt.
    private func send(_ command: String, timeout: Double) async -> String {
        guard let active, let writeCharacteristic else { obdPrint("TX \(command) skipped: no write characteristic"); return "" }
        obdPrint("TX \(command)")
        buffer = ""
        let type: CBCharacteristicWriteType = writeCharacteristic.properties.contains(.write) ? .withResponse : .withoutResponse
        let data = Data((command + "\r").utf8)
        let chunk = max(20, active.maximumWriteValueLength(for: type))
        return await withCheckedContinuation { continuation in
            reply = continuation
            var offset = 0
            while offset < data.count {
                let end = min(offset + chunk, data.count)
                active.writeValue(data.subdata(in: offset..<end), for: writeCharacteristic, type: type)
                offset = end
            }
            replyTimeout?.cancel()
            replyTimeout = Task { [weak self] in
                try? await Task.sleep(for: .seconds(timeout))
                guard !Task.isCancelled else { return }
                self?.finishReply(self?.buffer ?? "")
            }
        }
    }

    private func finishReply(_ text: String) {
        replyTimeout?.cancel()
        guard let continuation = reply else { return }
        reply = nil
        continuation.resume(returning: text)
    }

    fileprivate func received(_ data: Data) {
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else { return }
        obdPrint("RX \(text.debugDescription)")
        buffer += text
        if buffer.contains(">") { finishReply(buffer) }
    }

    fileprivate func chooseCharacteristics(on peripheral: CBPeripheral) {
        var best: (write: CBCharacteristic, notify: CBCharacteristic)?
        for service in peripheral.services ?? [] {
            let chars = service.characteristics ?? []
            let notify = chars.first { $0.properties.contains(.notify) || $0.properties.contains(.indicate) }
            let write = chars.first { $0.properties.contains(.write) || $0.properties.contains(.writeWithoutResponse) }
            guard let notify, let write else { continue }
            if best == nil || OBDBluetoothProfile.knownServices.contains(service.uuid.uuidString.uppercased()) {
                best = (write, notify)
            }
        }
        for service in peripheral.services ?? [] {
            obdPrint("service \(service.uuid.uuidString): \((service.characteristics ?? []).map { "\($0.uuid.uuidString)=\($0.properties.rawValue)" }.joined(separator: ", "))")
        }
        guard let best else {
            fail("This device doesn't look like an OBD adapter.")
            return
        }
        writeCharacteristic = best.write
        notifyCharacteristic = best.notify
        peripheral.setNotifyValue(true, for: best.notify)
        Task { [weak self] in
            await self?.initialiseAdapter()
        }
    }
}

// MARK: - CoreBluetooth

extension OBDService: CBCentralManagerDelegate, CBPeripheralDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        MainActor.assumeIsolated {
            obdPrint("BT state \(central.state.rawValue)")
            switch central.state {
            case .poweredOn: bluetooth = .ready
            case .poweredOff: bluetooth = .poweredOff
            case .unauthorized: bluetooth = .unauthorized
            case .unsupported: bluetooth = .unsupported
            default: bluetooth = .unknown
            }
            if bluetooth == .ready { beginScanningIfReady() }
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        MainActor.assumeIsolated {
            let name = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name
            // Unnamed devices are mostly other people's headphones and watches.
            obdPrint("seen \(name ?? "<unnamed>") rssi \(RSSI.intValue)")
            guard let name, !name.isEmpty else { return }
            peripherals[peripheral.identifier] = peripheral
            let item = Discovered(id: peripheral.identifier, name: name, rssi: RSSI.intValue)
            if let index = discovered.firstIndex(where: { $0.id == item.id }) {
                discovered[index] = item
            } else {
                discovered.append(item)
            }
            discovered.sort { $0.rssi > $1.rssi }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        MainActor.assumeIsolated {
            guard peripheral.identifier == activeId else { return }
            stopScan()
            peripheral.discoverServices(nil)
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        MainActor.assumeIsolated {
            guard peripheral.identifier == activeId else { return }
            fail("Couldn't connect to the adapter.")
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        MainActor.assumeIsolated {
            guard peripheral.identifier == activeId else { return }
            finishReply("")
            isChecking = false
            if case .failed = link { return }
            link = .disconnected
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        MainActor.assumeIsolated {
            let services = peripheral.services ?? []
            guard error == nil, !services.isEmpty else {
                fail("The adapter didn't offer a serial channel.")
                return
            }
            pendingServices = services.count
            services.forEach { peripheral.discoverCharacteristics(nil, for: $0) }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        MainActor.assumeIsolated {
            pendingServices -= 1
            if pendingServices <= 0 { chooseCharacteristics(on: peripheral) }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }
        MainActor.assumeIsolated { received(data) }
    }
}
