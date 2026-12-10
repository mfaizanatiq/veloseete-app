import XCTest
@testable import Veloseete

final class OBDProtocolTests: XCTestCase {
    private func value(_ text: String, _ reading: OBDReading) -> Double? {
        guard case .success(let bytes) = OBDParse.reply(text, for: reading) else { return nil }
        return reading.decode(bytes)
    }

    func testFuelLevelDecodesAsPercentOf255() throws {
        // 0x80 = 128 → 50.2 %
        let fuel = try XCTUnwrap(value("41 2F 80 \r\r>", .fuelLevel))
        XCTAssertEqual(fuel, 50.196, accuracy: 0.01)
    }

    func testSpeedAndCoolantTemperature() {
        XCTAssertEqual(value("410D3C\r\r>", .speed), 60)
        XCTAssertEqual(value("41055A\r\r>", .coolantTemp), 50) // 0x5A = 90, minus 40
    }

    func testOdometerIsFourBytesInTenthsOfAKm() {
        // 0x0001_E240 = 123456 → 12345.6 km
        XCTAssertEqual(value("41A60001E240\r\r>", .odometer) ?? 0, 12_345.6, accuracy: 0.01)
    }

    func testFuelRateAndBatteryUseTwoBytes() {
        XCTAssertEqual(value("415E0190\r>", .fuelRate) ?? 0, 20.0, accuracy: 0.001)   // 400 × 0.05
        XCTAssertEqual(value("41423A98\r>", .batteryVoltage) ?? 0, 15.0, accuracy: 0.001) // 15000 mV
    }

    func testSearchingBannerEchoAndSpacingAreIgnored() {
        let noisy = "010D\rSEARCHING...\r41 0D 1E \r\r>"
        XCTAssertEqual(value(noisy, .speed), 30)
    }

    func testNoDataAndUnsupportedAreReportedNotGuessed() {
        XCTAssertEqual(OBDParse.reply("NO DATA\r\r>", for: .odometer), .failure(.noData))
        XCTAssertEqual(OBDParse.reply("?\r\r>", for: .odometer), .failure(.unsupported))
    }

    func testAdapterErrorsAreSurfaced() {
        if case .failure(.adapterError) = OBDParse.reply("UNABLE TO CONNECT\r\r>", for: .speed) {} else {
            XCTFail("expected an adapter error")
        }
    }

    func testReplyForADifferentPidIsNotMistakenForThisOne() {
        XCTAssertNil(value("410D3C\r\r>", .fuelLevel))
    }

    func testAdapterVoltageReading() {
        XCTAssertEqual(OBDParse.adapterVoltage("ATRV\r12.6V\r\r>"), 12.6)
    }

    func testAdapterStoreRoundTripAndRename() {
        let defaults = UserDefaults(suiteName: "obd-test-\(UUID().uuidString)")!
        let id = UUID()
        MainActor.assumeIsolated {
            let store = OBDAdapterStore(defaults: defaults)
            store.add(id: id, advertisedName: "OBDII")
            store.update(id: id) { $0.customName = "Coolray"; $0.vehicleId = "car1" }
            let reloaded = OBDAdapterStore(defaults: defaults)
            XCTAssertEqual(reloaded.adapter(id: id)?.displayName, "Coolray")
            XCTAssertEqual(reloaded.adapter(id: id)?.vehicleId, "car1")
            reloaded.remove(id: id)
            XCTAssertTrue(OBDAdapterStore(defaults: defaults).adapters.isEmpty)
        }
    }
}
