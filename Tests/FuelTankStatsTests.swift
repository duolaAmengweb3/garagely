import XCTest
@testable import Garagely

@MainActor
final class FuelTankStatsTests: XCTestCase {
    private func fill(_ mileage: Int, volume: Double = 10, full: Bool = true,
                      energy: EnergyKind = .gas) -> FuelEntry {
        FuelEntry(date: Date(), mileage: mileage, volume: volume, cost: 0,
                  isFull: full, energyKind: energy)
    }

    func testZeroToIntMaxKeepsExactDistanceAndCanDisplayIt() throws {
        let stats = try XCTUnwrap(FuelTankStats.calculate([fill(0), fill(Int.max)]))
        XCTAssertEqual(stats.averageDistance, Decimal(Int.max))
        XCTAssertEqual(stats.averageDistanceText(locale: Locale(identifier: "en_US")),
                       "9,223,372,036,854,775,807")
        XCTAssertEqual(stats.best, Double(Int.max) / 10)
        XCTAssertEqual(stats.worst, stats.best)
    }

    func testNormalTanksAndWholeDistanceTruncation() throws {
        let stats = try XCTUnwrap(FuelTankStats.calculate([fill(1651), fill(1000), fill(1300)]))
        XCTAssertEqual(stats.best, 35.1, accuracy: 0.0001)
        XCTAssertEqual(stats.worst, 30)
        XCTAssertEqual(stats.averageDistance, Decimal(string: "325.5"))
        XCTAssertEqual(stats.averageDistanceText(locale: Locale(identifier: "en_US")), "325")
    }

    func testPartialElectricAndInvalidLegacyEntriesDoNotProduceBogusStats() throws {
        let stats = try XCTUnwrap(FuelTankStats.calculate([
            fill(1000), fill(1100, full: false), fill(1200, energy: .electric), fill(1300)
        ]))
        XCTAssertEqual(stats.averageDistance, 300)
        XCTAssertNil(FuelTankStats.calculate([fill(Int.min), fill(Int.max)]))
        XCTAssertNil(FuelTankStats.calculate([fill(0)]))
        XCTAssertNil(FuelTankStats.calculate([fill(0), fill(100, volume: 0)]))
        XCTAssertNil(FuelTankStats.calculate([fill(0), fill(100, volume: .nan)]))
    }
}
