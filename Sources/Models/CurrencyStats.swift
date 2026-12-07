import Foundation

/// Historical records retain their currency even if their vehicle changes currency.
struct CurrencyStats {
    let records: [ServiceRecord]
    let fuel: [FuelEntry]
    let expenses: [Expense]
    init(vehicles: [Vehicle], currency: String, since: Date? = nil) {
        records = vehicles.flatMap(\.records).filter { $0.currencyCode == currency && (since == nil || $0.date >= since!) }
        fuel = vehicles.flatMap(\.fuelEntries).filter { $0.currencyCode == currency && (since == nil || $0.date >= since!) }
        expenses = vehicles.flatMap(\.expenses).filter { $0.currencyCode == currency && (since == nil || $0.date >= since!) }
    }
    var total: Double {
        records.reduce(0) { $0 + $1.cost } + fuel.reduce(0) { $0 + $1.cost } + expenses.reduce(0) { $0 + $1.amount }
    }
    var costPerDistance: Double? {
        let mileages = (records.map(\.mileage) + fuel.map(\.mileage) + expenses.compactMap(\.mileage)).filter { $0 > 0 }
        guard let lo = mileages.min(), let hi = mileages.max(), hi > lo else { return nil }
        return total / Double(hi - lo)
    }
}
