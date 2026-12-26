import Foundation


let cases: [(String, Int?)] = [
    ("3", 180), ("3 minutes", 180), ("3 min", 180), ("3min", 180), ("3;05", 185), ("3:05", 185),
    ("3 minutes and 5 seconds", 185), ("3m5", 185), ("3m 5s", 185), ("1h 20", 4800), ("1.5h", 5400),
    ("90s", 90), (":30", 30), ("1:02:03", 3723), ("90:00", 5400), (" 10 SEC ", 10), ("1 hour, 5 min", 3900),
    ("", nil), ("abc", nil), ("0", nil), ("3:", nil), ("3:75", nil), ("3 bananas", nil), ("5s 3", nil),
    ("1.2.3", nil), ("99999999999999999999", nil), ("3 and 5", 185),
]
var failures = 0
for (input, expected) in cases where parseDuration(input) != expected {
    failures += 1
    print("FAIL \"\(input)\": got \(String(describing: parseDuration(input))), want \(String(describing: expected))")
}
print("\(cases.count - failures)/\(cases.count) passed")
exit(failures > 0 ? 1 : 0)
