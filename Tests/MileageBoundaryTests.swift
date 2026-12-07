import XCTest
@testable import Garagely

final class MileageBoundaryTests: XCTestCase {
    func testCheckedAdditionAndStandardReminderBoundaries() {
        XCTAssertEqual(NumericInput.parseInt(String(Int.max)), Int.max)
        XCTAssertEqual(MileageMath.adding(5000, to: Int.max - 5000), Int.max)
        XCTAssertNil(MileageMath.adding(5000, to: Int.max - 4999))
        XCTAssertNil(MileageMath.adding(1, to: Int.max))
        XCTAssertNil(MileageMath.adding(Int.max, to: 1))
        XCTAssertNil(MileageMath.adding(-1, to: 10))
        XCTAssertNil(MileageMath.adding(0, to: 10))
        XCTAssertNil(MileageMath.adding(1, to: -1))
        XCTAssertEqual(MileageMath.standardSchedule(mileage: 10000, usesLiquidFuel: true), .init(service: 15000, tires: 16000))
        XCTAssertEqual(MileageMath.standardSchedule(mileage: 10000, usesLiquidFuel: false), .init(service: 30000, tires: 16000))
        XCTAssertEqual(MileageMath.standardSchedule(mileage: Int.max - 6000, usesLiquidFuel: true)?.tires, Int.max)
        XCTAssertNil(MileageMath.standardSchedule(mileage: Int.max - 5999, usesLiquidFuel: true))
        XCTAssertEqual(MileageMath.standardSchedule(mileage: Int.max - 20000, usesLiquidFuel: false)?.service, Int.max)
        XCTAssertNil(MileageMath.standardSchedule(mileage: Int.max - 19999, usesLiquidFuel: false))
        XCTAssertNil(MileageMath.standardSchedule(mileage: Int.max, usesLiquidFuel: true))
        XCTAssertNil(MileageMath.standardSchedule(mileage: Int.max, usesLiquidFuel: false))
    }
    @MainActor
    func testReminderOverflowDoesNotPartiallyMutateTheSchedule() {
        let originalDate = Date(timeIntervalSince1970: 1000)
        let reminder = Reminder(kind: .oil, title: "Oil", dueMileage: 10000, intervalMiles: 5000)
        reminder.anchorMileage = 5000; reminder.anchorDate = originalDate; reminder.snoozedUntil = originalDate
        XCTAssertFalse(reminder.canComplete(loggedMileage: Int.max, loggedDate: Date()))
        XCTAssertFalse(reminder.complete(loggedMileage: Int.max, loggedDate: Date()))
        XCTAssertEqual(reminder.dueMileage, 10000)
        XCTAssertEqual(reminder.anchorMileage, 5000)
        XCTAssertEqual(reminder.anchorDate, originalDate)
        XCTAssertEqual(reminder.snoozedUntil, originalDate)
        XCTAssertTrue(reminder.complete(loggedMileage: Int.max - 5000, loggedDate: originalDate))
        XCTAssertEqual(reminder.dueMileage, Int.max)
        XCTAssertEqual(reminder.anchorMileage, Int.max - 5000)
        XCTAssertNil(reminder.snoozedUntil)
    }
    @MainActor
    func testExtremeMileagePredictionDoesNotConvertOutOfRangeDoubleToInt() {
        let vehicle = Vehicle(name: "Boundary", make: "", modelName: "", year: 2020, colorHex: 0, currentMileage: 0)
        // Negative legacy input would overflow target-currentMileage without the check.
        vehicle.currentMileage = Int.min
        XCTAssertNil(vehicle.predictedDate(forMileage: Int.max))
        vehicle.currentMileage = 0
        _ = vehicle.predictedDate(forMileage: Int.max) // Calendar may return nil; must not trap.
        XCTAssertNotNil(vehicle.predictedDate(forMileage: 5000))
    }
}
