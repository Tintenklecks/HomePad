import Foundation
import Testing

@testable import HomePad

@Test func weekForecast() throws {
  let dates = (1...7).map { "2026-12-0" + String($0) }
  let sun = dates.map { $0 + "T07:00" }
  let numbers = [Double?](repeating: 1, count: 7)
  let daily = Forecast.Daily(
    time: dates, sunrise: sun, sunset: sun, weather_code: Array(repeating: 1, count: 7),
    temperature_2m_min: numbers, temperature_2m_max: numbers,
    precipitation_probability_max: numbers, uv_index_max: numbers, wind_speed_10m_max: numbers)
  let hourly = Forecast.Hourly(
    time: sun, temperature_2m: numbers, precipitation_probability: [0, 80, nil, 0, 0, 0, 0],
    wind_speed_10m: numbers, weather_code: Array(repeating: 71, count: 7))
  let card = try Forecast(
    current: .init(temperature_2m: 1, weather_code: 0, time: sun[0]), daily: daily, hourly: hourly
  ).card(place: "Test")
  #expect(card.lists?.count == 7)
  #expect(card.lists?[2].entries.first?.title.contains("Schnee") == true)
  #expect(card.note?.contains("02.12") == true)
}
