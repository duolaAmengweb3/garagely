import Foundation

/// Local decimal separators are authoritative. An alternate decimal separator is
/// accepted only when it cannot be confused with a three-digit thousands group.
enum NumericInput {
    static func parseDouble(_ text: String, locale: Locale = .current) -> Double? {
        guard let normalized = normalize(text, locale: locale, integer: false),
              let value = Double(normalized), value.isFinite else { return nil }
        return value
    }
    static func parseInt(_ text: String, locale: Locale = .current) -> Int? {
        guard let normalized = normalize(text, locale: locale, integer: true) else { return nil }
        return Int(normalized) // No floating-point conversion, truncation or overflow.
    }
    static func text(_ value: Double, locale: Locale = .current) -> String {
        // String's round-trip representation avoids rounding old values on edit.
        NSDecimalNumber(string: String(value), locale: Locale(identifier: "en_US_POSIX")).stringValue.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
    }
    static func text(_ value: Int, locale: Locale = .current) -> String { String(value) }
    static func isBlank(_ value: String) -> Bool { value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    static func optionalIntValid(_ text: String, positive: Bool = false) -> Bool {
        isBlank(text) || parseInt(text).map { positive ? $0 > 0 : $0 >= 0 } == true
    }
    static func optionalDoubleValid(_ text: String) -> Bool {
        isBlank(text) || parseDouble(text).map { $0 >= 0 } == true
    }
    static let help = "Enter a valid number using your region’s decimal separator. Use spaces for thousands; ambiguous separators are not accepted."

    private static func normalize(_ text: String, locale: Locale, integer: Bool) -> String? {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .replacingOccurrences(of: "\u{202f}", with: " ")
        guard !s.isEmpty else { return nil }
        var sign = ""
        if s.first == "-" || s.first == "+" { sign = String(s.removeFirst()) }
        guard !s.isEmpty, s.allSatisfy({ ("0"..."9").contains($0) || "., ".contains($0) }) else { return nil }
        let local = locale.decimalSeparator ?? "."
        let other = local == "," ? "." : ","
        var decimal: String?
        if s.contains(local) {
            guard !integer, s.components(separatedBy: local).count == 2 else { return nil }
            decimal = local
        } else if s.contains(other) {
            let parts = s.components(separatedBy: other)
            if integer {
                // Integer fields only accept complete thousands groups.
                guard grouped(s, separator: other) != nil else { return nil }
            } else if parts.count == 2 {
                guard parts[1].count != 3 else { return nil } // 1,234 / 1.234 is ambiguous.
                decimal = other
            } else {
                guard grouped(s, separator: other) != nil else { return nil }
            }
        }
        let parts = decimal.map { s.components(separatedBy: $0) } ?? [s]
        guard parts.count <= 2 else { return nil }
        var whole = parts[0]
        let separators = [" ", other].filter { whole.contains($0) }
        guard separators.count <= 1 else { return nil }
        if let separator = separators.first {
            guard let ungrouped = grouped(whole, separator: separator) else { return nil }
            whole = ungrouped
        }
        guard !whole.isEmpty, whole.allSatisfy({ ("0"..."9").contains($0) }) else { return nil }
        if parts.count == 2 {
            let fraction = parts[1]
            guard !fraction.isEmpty, fraction.allSatisfy({ ("0"..."9").contains($0) }) else { return nil }
            return sign + whole + "." + fraction
        }
        return sign + whole
    }
    private static func grouped(_ s: String, separator: String) -> String? {
        let groups = s.components(separatedBy: separator)
        guard groups.count > 1, (1...3).contains(groups[0].count),
              groups.allSatisfy({ !$0.isEmpty && $0.allSatisfy({ ("0"..."9").contains($0) }) }),
              groups.dropFirst().allSatisfy({ $0.count == 3 }) else { return nil }
        return groups.joined()
    }
}
