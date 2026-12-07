import Foundation

/// Shared by the fuel screen and its regression tests. Distances stay exact even at Int.max.
struct FuelTankStats {
    let best: Double
    let worst: Double
    let averageDistance: Decimal

    static func calculate(_ entries: [FuelEntry]) -> FuelTankStats? {
        let fills = entries.filter { $0.isFull && !$0.isElectric }.sorted { $0.mileage < $1.mileage }
        guard fills.count >= 2, fills.allSatisfy({ $0.mileage >= 0 }) else { return nil }
        var totalDistance = Decimal.zero
        var economies: [Double] = []
        for i in 1..<fills.count {
            let distance = fills[i].mileage.subtractingReportingOverflow(fills[i - 1].mileage)
            guard !distance.overflow else { return nil }
            totalDistance += Decimal(distance.partialValue)
            let volume = fills[i].volume
            if volume > 0, volume.isFinite {
                let economy = Double(distance.partialValue) / volume
                if economy.isFinite { economies.append(economy) }
            }
        }
        guard let best = economies.max(), let worst = economies.min() else { return nil }
        return FuelTankStats(best: best, worst: worst,
                             averageDistance: totalDistance / Decimal(fills.count - 1))
    }

    func averageDistanceText(locale: Locale = .current) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        // Keep the existing whole-distance truncation without a lossy Double -> Int conversion.
        formatter.roundingMode = .down
        return formatter.string(from: NSDecimalNumber(decimal: averageDistance)) ?? "—"
    }
}
