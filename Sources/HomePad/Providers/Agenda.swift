import EventKit
import Foundation

enum Agenda {
  static func read(_ access: Permissions) async -> Card {
    let store = EKEventStore()
    let now = Date.now
    let calendar = Calendar.current
    let details = access.shares("agenda")
    var rows = [[String]]()
    var lists = [PanelList]()
    if access.calendar {
      var value = "Kein Zugriff"
      let start = calendar.startOfDay(for: now)
      if EKEventStore.authorizationStatus(for: .event) == .fullAccess,
        let end = calendar.date(byAdding: .day, value: details ? 30 : 1, to: start)
      {
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        let events = store.events(matching: predicate)
        if details {
          let upcoming = events.filter { $0.status != .canceled && $0.endDate > now }
            .sorted { $0.startDate < $1.startDate }
          let list = PanelList(
            "Termine",
            upcoming.map {
              .init(
                title: $0.title ?? "Ohne Titel", detail: label($0.startDate, allDay: $0.isAllDay))
            })
          lists.append(list)
          value = String(list.total)
        } else {
          value = String(events.count)
        }
      }
      rows.append([details ? "Termine · 30 Tage" : "Termine heute", value])
    }
    if access.reminders {
      var value = "Kein Zugriff"
      if EKEventStore.authorizationStatus(for: .reminder) == .fullAccess {
        let pred = store.predicateForIncompleteReminders(
          withDueDateStarting: nil, ending: nil, calendars: nil)
        let result: (String, PanelList?) = await withCheckedContinuation { done in
          store.fetchReminders(matching: pred) { tasks in
            guard let tasks else {
              done.resume(returning: ("Unbekannt", nil))
              return
            }
            let entries: [PanelList.Entry] =
              details
              ? tasks.sorted {
                ($0.dueDateComponents?.date ?? .distantFuture)
                  < ($1.dueDateComponents?.date ?? .distantFuture)
              }.map {
                let due = $0.dueDateComponents
                return .init(
                  title: $0.title ?? "Ohne Titel",
                  detail: due?.date.map { label($0, allDay: due?.hour == nil) } ?? "Ohne Termin")
              } : []
            done.resume(
              returning: (String(tasks.count), details ? PanelList("Aufgaben", entries) : nil))
          }
        }
        value = result.0
        if let list = result.1 { lists.append(list) }
      }
      rows.append(["Offene Aufgaben", value])
    }
    return Card(rows: rows, lists: lists.isEmpty ? nil : lists)
  }

  static func label(_ date: Date, allDay: Bool) -> String {
    let format = DateFormatter()
    format.dateFormat = allDay ? "dd.MM." : "dd.MM. HH:mm"
    return format.string(from: date)
  }
}
