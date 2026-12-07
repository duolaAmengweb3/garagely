import XCTest
import SwiftData
@testable import Garagely

final class FeedbackTests: XCTestCase {
    func testRegionalDecimalsGroupingAndInvalidInputs() {
        for id in ["sv_SE", "de_DE", "en_US", "fr_CA"] {
            let locale = Locale(identifier: id)
            XCTAssertEqual(NumericInput.parseDouble("42,5", locale: locale), 42.5, id)
            XCTAssertEqual(NumericInput.parseDouble("42.5", locale: locale), 42.5, id)
            for space in [" ", "\u{00a0}", "\u{202f}"] {
                XCTAssertEqual(NumericInput.parseInt("12\(space)500", locale: locale), 12500)
                XCTAssertEqual(NumericInput.parseDouble("12\(space)500,50", locale: locale), 12500.5)
            }
            for value in [42.5, 1234.56789, 0.0000001, 9000000.125] {
                XCTAssertEqual(NumericInput.parseDouble(NumericInput.text(value, locale: locale), locale: locale), value)
            }
            for bad in ["nan", "inf", "12abc", "12 50", "1,2.3", "1..5", "1,,5", "", " ", "--5"] {
                XCTAssertNil(NumericInput.parseDouble(bad, locale: locale), "\(id): \(bad)")
            }
            for bad in ["1.5", "1,5", "1.0", "1,0", "9223372036854775808"] {
                XCTAssertNil(NumericInput.parseInt(bad, locale: locale), "\(id): \(bad)")
            }
        }
        XCTAssertNil(NumericInput.parseDouble("1,234", locale: Locale(identifier: "en_US")))
        XCTAssertNil(NumericInput.parseDouble("1.234", locale: Locale(identifier: "de_DE")))
        XCTAssertEqual(NumericInput.parseDouble("1,234.50", locale: Locale(identifier: "en_US")), 1234.5)
        XCTAssertEqual(NumericInput.parseDouble("1.234,50", locale: Locale(identifier: "de_DE")), 1234.5)
        XCTAssertEqual(NumericInput.parseInt("1,234", locale: Locale(identifier: "en_US")), 1234)
        XCTAssertEqual(NumericInput.parseInt("1.234", locale: Locale(identifier: "de_DE")), 1234)
        XCTAssertEqual(NumericInput.parseInt("1,234,567", locale: Locale(identifier: "en_US")), 1234567)
        XCTAssertEqual(NumericInput.parseDouble("1,234,567", locale: Locale(identifier: "en_US")), 1234567)
        XCTAssertEqual(NumericInput.parseInt("1.234.567", locale: Locale(identifier: "de_DE")), 1234567)
        XCTAssertEqual(Currencies.defaultCode(locale: Locale(identifier: "ar_AE")), "AED")
        XCTAssertEqual(Currencies.defaultCode(locale: Locale(identifier: "en_CA")), "CAD")
    }

    @MainActor
    func testOldRecordsKeepCurrencyAndStatsNeverAddDifferentCurrencies() throws {
        let container = try ModelContainer(for: Vehicle.self, ServiceRecord.self, FuelEntry.self, Expense.self, Reminder.self, Attachment.self, ServiceTemplate.self, EVReading.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let vehicle = Vehicle(name: "Canadian car", make: "", modelName: "", year: 2020, colorHex: 0, currentMileage: 3000, currencyCode: "CAD")
        context.insert(vehicle)
        let service = ServiceRecord(kind: .oil, title: "Oil", date: Date(), mileage: 1000, cost: 100.125)
        service.currencyCode = "CAD"; service.vehicle = vehicle; context.insert(service)
        let fuel = FuelEntry(date: Date(), mileage: 2000, volume: 42.5, cost: 50)
        fuel.currencyCode = "CAD"; fuel.vehicle = vehicle; context.insert(fuel)
        let expense = Expense(category: .other, amount: 900, date: Date(), mileage: 3000, currencyCode: "USD")
        expense.vehicle = vehicle; context.insert(expense)
        try context.save()
        vehicle.currencyCode = "AED"
        // Same edit round trip used by the forms, without rounding existing amounts.
        for id in ["sv_SE", "de_DE", "en_US", "fr_CA"] {
            let locale = Locale(identifier: id)
            service.cost = try XCTUnwrap(NumericInput.parseDouble(NumericInput.text(service.cost, locale: locale), locale: locale))
        }
        try context.save()
        XCTAssertEqual(service.currencyCode, "CAD")
        XCTAssertEqual(fuel.currencyCode, "CAD")
        XCTAssertEqual(expense.currencyCode, "USD")
        XCTAssertEqual(service.cost, 100.125)
        XCTAssertEqual(CurrencyStats(vehicles: [vehicle], currency: "CAD").total, 150.125)
        XCTAssertEqual(CurrencyStats(vehicles: [vehicle], currency: "USD").total, 900)
        XCTAssertEqual(CurrencyStats(vehicles: [vehicle], currency: "AED").total, 0)
        XCTAssertEqual(CurrencyStats(vehicles: [vehicle], currency: "CAD").costPerDistance, 0.150125)
        XCTAssertNil(CurrencyStats(vehicles: [vehicle], currency: "USD").costPerDistance)
        XCTAssertEqual(CurrencyStats(vehicles: [vehicle], currency: "CAD", since: Date().addingTimeInterval(60)).total, 0)
    }
}
