import Foundation

/// Turns loose human input into seconds. Accepts "3", "3 min", "3 minutes 5 seconds",
/// "3m5", "1.5h", "90s", "3:05", "3;05" and "1:02:03". A bare number means minutes.
func parseDuration(_ input: String) -> Int? {
    let text = input.lowercased()
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: ";", with: ":")
    let seconds = text.contains(":") ? parseClock(text) : parseUnits(text)
    guard let seconds, seconds >= 1, seconds < 360_000 else { return nil }
    return Int(seconds.rounded())
}

private func parseClock(_ text: String) -> Double? {
    let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        .map { $0.trimmingCharacters(in: .whitespaces) }
    guard (2...3).contains(parts.count) else { return nil }
    var total = 0.0
    for (i, part) in parts.enumerated() {
        if i == 0 && part.isEmpty { continue }  // ":30"
        guard part.count <= 4, part.allSatisfy({ "0"..."9" ~= $0 }), let n = Double(part)
        else { return nil }
        if i > 0 && n >= 60 { return nil }
        total = total * 60 + n
    }
    return total
}

private func parseUnits(_ text: String) -> Double? {
    let units: [String: Double] = [
        "h": 3600, "hr": 3600, "hrs": 3600, "hour": 3600, "hours": 3600,
        "m": 60, "min": 60, "mins": 60, "minute": 60, "minutes": 60,
        "s": 1, "sec": 1, "secs": 1, "second": 1, "seconds": 1,
    ]
    let scanner = Scanner(string: text)
    scanner.charactersToBeSkipped = CharacterSet.whitespaces.union(CharacterSet(charactersIn: ","))
    let numeric = CharacterSet(charactersIn: "0123456789.")
    var total = 0.0
    var previous: Double?
    var found = false

    while !scanner.isAtEnd {
        if found { _ = scanner.scanString("and") }
        guard let digits = scanner.scanCharacters(from: numeric), let n = Double(digits)
        else { return nil }
        let unit: Double
        let mark = scanner.currentIndex
        if let word = scanner.scanCharacters(from: .lowercaseLetters), word != "and" {
            guard let known = units[word] else { return nil }
            unit = known
        } else {
            scanner.currentIndex = mark
            // "3m 5" means 3 minutes 5 seconds; a lone "3" means minutes.
            if let previous {
                guard previous > 1 else { return nil }
                unit = previous / 60
            } else {
                unit = 60
            }
        }
        if let previous, unit >= previous { return nil }
        total += n * unit
        previous = unit
        found = true
    }
    return found ? total : nil
}

func formatDuration(_ seconds: Int) -> String {
    let (h, m, s) = (seconds / 3600, seconds / 60 % 60, seconds % 60)
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
}
