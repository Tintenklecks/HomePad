import Foundation

struct Forecast: Decodable {
  struct Current: Decodable {
    let temperature_2m: Double
    let weather_code: Int
    let time: String
  }
  struct Daily: Decodable {
    let time, sunrise, sunset: [String]
    let weather_code: [Int]
    let temperature_2m_min, temperature_2m_max, precipitation_probability_max, uv_index_max,
      wind_speed_10m_max: [Double?]
  }
  struct Hourly: Decodable {
    let time: [String]
    let temperature_2m, precipitation_probability, wind_speed_10m: [Double?]
    let weather_code: [Int?]
  }
  let current: Current
  let daily: Daily
  let hourly: Hourly

  static let fields =
    "current=temperature_2m,weather_code&forecast_days=7&timezone=auto"
    + "&daily=weather_code,temperature_2m_min,temperature_2m_max,precipitation_probability_max,uv_index_max,wind_speed_10m_max,sunrise,sunset"
    + "&hourly=temperature_2m,precipitation_probability,weather_code,wind_speed_10m"

  static func condition(_ code: Int) -> String {
    switch code {
    case 0: "Klar"
    case 1: "Meist klar"
    case 2: "Leicht bewölkt"
    case 3: "Bedeckt"
    case 45, 48: "Nebel"
    case 51...57: "Nieselregen"
    case 61...67: "Regen"
    case 71...77, 85, 86: "Schnee"
    case 80...82: "Schauer"
    case 95...99: "Gewitter"
    default: "–"
    }
  }

  func card(place: String) throws -> Card {
    guard (-120...90).contains(current.temperature_2m) else { throw Failure.invalid }
    let count = hourly.time.count
    guard daily.time.count == 7,
      [
        daily.sunrise.count, daily.sunset.count, daily.weather_code.count,
        daily.temperature_2m_min.count, daily.temperature_2m_max.count,
        daily.precipitation_probability_max.count,
        daily.uv_index_max.count, daily.wind_speed_10m_max.count,
      ].allSatisfy({ $0 == 7 }),
      [
        hourly.temperature_2m.count, hourly.weather_code.count,
        hourly.precipitation_probability.count,
        hourly.wind_speed_10m.count,
      ].allSatisfy({ $0 == count })
    else { throw Failure.invalid }
    func value(_ n: Double?, _ unit: String) -> String {
      guard let n, abs(n) < 10000 else { return "–" }
      return String(Int(n.rounded())) + unit
    }
    let date = DateFormatter()
    date.locale = Locale(identifier: "en_US_POSIX")
    date.dateFormat = "yyyy-MM-dd"
    let label = DateFormatter()
    label.locale = Locale(identifier: "de_CH")
    label.dateFormat = "EEE dd.MM."
    var lists = [PanelList]()
    for i in daily.time.indices {
      let day = daily.time[i]
      let hours = hourly.time.indices.filter { hourly.time[$0].hasPrefix(day + "T") }
      let entries = hours.map { h in
        PanelList.Entry(
          title: Self.condition(hourly.weather_code[h] ?? -1) + " · "
            + value(hourly.temperature_2m[h], "°") + " · Regen "
            + value(hourly.precipitation_probability[h], "%")
            + " · Wind " + value(hourly.wind_speed_10m[h], " km/h"),
          detail: String(hourly.time[h].suffix(5)))
      }
      let title = [
        date.date(from: day).map(label.string(from:)) ?? day, Self.condition(daily.weather_code[i]),
        value(daily.temperature_2m_min[i], "°") + " / " + value(daily.temperature_2m_max[i], "°"),
        value(daily.precipitation_probability_max[i], "%"),
      ].joined(separator: " · ")
      var list = PanelList(title, entries)
      list.subtitle =
        "Sonne " + daily.sunrise[i].suffix(5) + " – " + daily.sunset[i].suffix(5)
        + " · UV " + value(daily.uv_index_max[i], "") + " · Wind bis "
        + value(daily.wind_speed_10m_max[i], " km/h")
      lists.append(list)
    }
    let next = hourly.time.indices.first {
      hourly.time[$0] >= current.time && (hourly.precipitation_probability[$0] ?? 0) >= 50
    }
    let hint = next.map { h in
      "Ab "
        + String(
          hourly.time[h].prefix(10).suffix(5).split(separator: "-").reversed().joined(
            separator: ".")) + " " + hourly.time[h].suffix(5)
        + " Uhr mindestens 50 % Niederschlagswahrscheinlichkeit"
    }
    return Card(
      note: hint, lists: lists, place: place, temp: Int(current.temperature_2m.rounded()),
      label: Self.condition(current.weather_code), code: current.weather_code)
  }
}
