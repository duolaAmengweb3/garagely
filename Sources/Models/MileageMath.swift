import Foundation

/// Odometers and positive intervals are stored as Int; never wrap or clamp a due mileage.
enum MileageMath {
    static let overflowMessage = "The odometer and reminder interval are too large to combine. Enter a smaller value."
    struct StandardSchedule: Equatable { let service: Int; let tires: Int }

    static func adding(_ interval: Int, to mileage: Int) -> Int? {
        guard mileage >= 0, interval > 0 else { return nil }
        let result = mileage.addingReportingOverflow(interval)
        return result.overflow ? nil : result.partialValue
    }

    static func standardSchedule(mileage: Int, usesLiquidFuel: Bool) -> StandardSchedule? {
        guard let service = adding(usesLiquidFuel ? 5_000 : 20_000, to: mileage),
              let tires = adding(6_000, to: mileage) else { return nil }
        return StandardSchedule(service: service, tires: tires)
    }
}
