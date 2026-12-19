import Foundation

// Each invocation returns one UTF-8 JSON object on standard output.
var calendar = Calendar(identifier: .iso8601)
calendar.timeZone = .current
let now = Date()
let week = calendar.component(.weekOfYear, from: now)
let year = calendar.component(.yearForWeekOfYear, from: now)
let day = calendar.ordinality(of: .day, in: .year, for: now) ?? 0
let rows = [
  ["Kalenderwoche", String(week)], ["ISO-Jahr", String(year)], ["Tag im Jahr", String(day)],
]
FileHandle.standardOutput.write(try JSONEncoder().encode(["rows": rows]))
