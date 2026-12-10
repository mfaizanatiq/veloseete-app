import Foundation

/// The readings an adapter can give. Whether a given car answers each is found out by asking.
enum OBDReading: String, CaseIterable, Codable, Identifiable {
    case fuelLevel
    case speed
    case odometer
    case fuelRate
    case batteryVoltage
    case coolantTemp

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fuelLevel: "Fuel level"
        case .speed: "Speed"
        case .odometer: "Odometer"
        case .fuelRate: "Fuel rate"
        case .batteryVoltage: "Battery voltage"
        case .coolantTemp: "Coolant temperature"
        }
    }

    var unit: String {
        switch self {
        case .fuelLevel: "%"
        case .speed: "km/h"
        case .odometer: "km"
        case .fuelRate: "L/h"
        case .batteryVoltage: "V"
        case .coolantTemp: "°C"
        }
    }

    /// Standard OBD-II mode 01 request for this reading.
    var request: String {
        switch self {
        case .fuelLevel: "012F"
        case .speed: "010D"
        case .odometer: "01A6"
        case .fuelRate: "015E"
        case .batteryVoltage: "0142"
        case .coolantTemp: "0105"
        }
    }

    /// PID byte echoed back in the reply (`41 <pid> …`).
    var pid: UInt8 {
        switch self {
        case .fuelLevel: 0x2F
        case .speed: 0x0D
        case .odometer: 0xA6
        case .fuelRate: 0x5E
        case .batteryVoltage: 0x42
        case .coolantTemp: 0x05
        }
    }

    /// Bytes of data this PID carries after the PID byte.
    var dataLength: Int {
        switch self {
        case .fuelLevel, .speed, .coolantTemp: 1
        case .fuelRate, .batteryVoltage: 2
        case .odometer: 4
        }
    }

    /// Decodes the data bytes into this reading's unit.
    func decode(_ bytes: [UInt8]) -> Double? {
        guard bytes.count >= dataLength else { return nil }
        switch self {
        case .fuelLevel: return Double(bytes[0]) * 100 / 255
        case .speed: return Double(bytes[0])
        case .coolantTemp: return Double(bytes[0]) - 40
        case .fuelRate: return Double(Int(bytes[0]) << 8 | Int(bytes[1])) * 0.05
        case .batteryVoltage: return Double(Int(bytes[0]) << 8 | Int(bytes[1])) / 1000
        case .odometer:
            let raw = (Int(bytes[0]) << 24) | (Int(bytes[1]) << 16) | (Int(bytes[2]) << 8) | Int(bytes[3])
            return Double(raw) * 0.1
        }
    }
}

enum OBDParse {
    enum Failure: Error, Equatable {
        case noData
        case unsupported
        case adapterError(String)
        case malformed
    }

    /// Turns the raw text an ELM327-style adapter sends back (echo, "SEARCHING...", spaces,
    /// line breaks, the trailing ">") into the data bytes of one reply, or says why not.
    static func reply(_ raw: String, for reading: OBDReading) -> Result<[UInt8], Failure> {
        let upper = raw.uppercased()
        for marker in ["UNABLE TO CONNECT", "BUS INIT", "CAN ERROR", "BUFFER FULL", "BUS BUSY", "FB ERROR", "DATA ERROR", "STOPPED"]
            where upper.contains(marker) {
            return .failure(.adapterError(marker.capitalized))
        }
        if upper.contains("NO DATA") { return .failure(.noData) }
        if upper.contains("?") { return .failure(.unsupported) }

        // Keep only hex lines; the adapter may echo the request or say SEARCHING first.
        let lines = upper
            .components(separatedBy: CharacterSet(charactersIn: "\r\n>"))
            .map { $0.filter { $0.isHexDigit } }
            .filter { !$0.isEmpty && $0.count % 2 == 0 }

        let expected = String(format: "41%02X", reading.pid)
        for line in lines {
            guard let range = line.range(of: expected) else { continue }
            let hex = line[range.upperBound...]
            let bytes = stride(from: 0, to: hex.count - 1, by: 2).compactMap { offset -> UInt8? in
                let start = hex.index(hex.startIndex, offsetBy: offset)
                let end = hex.index(start, offsetBy: 2)
                return UInt8(hex[start..<end], radix: 16)
            }
            if bytes.count >= reading.dataLength { return .success(Array(bytes.prefix(reading.dataLength))) }
        }
        return .failure(lines.isEmpty ? .noData : .malformed)
    }

    /// Battery voltage the adapter itself measures (`ATRV` → "12.6V").
    static func adapterVoltage(_ raw: String) -> Double? {
        let cleaned = raw.uppercased().replacingOccurrences(of: "V", with: "")
        let scanner = cleaned.components(separatedBy: CharacterSet(charactersIn: "\r\n> ")).first { Double($0) != nil }
        return scanner.flatMap(Double.init)
    }
}

/// Characteristic UUIDs that cheap and branded BLE adapters commonly expose for the serial bridge.
enum OBDBluetoothProfile {
    /// Service UUID strings that usually carry the ELM327 serial channel.
    static let knownServices = ["FFF0", "FFE0", "18F0", "E7810A71-73AE-499D-8C15-FAA9AEF0C3F2", "BEEF", "FFF1"]
}
