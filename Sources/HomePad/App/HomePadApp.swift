import SwiftUI

@main struct HomePadApp: App {
  @State private var service: Service
  init() {
    let model = Service()
    _service = State(initialValue: model)
    model.start()
  }
  var body: some Scene {
    Window("HomePad", id: "preferences") {
      Preferences(service: service)
        .frame(width: 650, height: 520)
        .onAppear { NSApp.activate(ignoringOtherApps: true) }
    }
    .windowResizability(.contentSize)
    MenuBarExtra("HomePad", systemImage: "mountain.2.fill") {
      MainMenu(service: service)
    }
  }
}

private struct MainMenu: View {
  let service: Service
  @Environment(\.openWindow) private var openWindow
  var body: some View {
    Text(service.lanReady ? service.panelURL : tr("HomePad · nur lokal"))
    if service.lanReady {
      Button(tr("iPad-Adresse kopieren")) { service.copyURL() }
    }
    if let url = URL(string: "http://127.0.0.1:8787/") {
      Link(tr("Dashboard öffnen"), destination: url).disabled(!service.localReady)
    }
    Divider()
    Button(tr("Einstellungen und Plugins …")) {
      NSApp.activate(ignoringOtherApps: true)
      openWindow(id: "preferences")
    }.keyboardShortcut(",")
    if let url = URL(string: "http://127.0.0.1:8788/") {
      Link(tr("Web-Administration"), destination: url).disabled(!service.adminReady)
    }
    Button(tr("Plugin-Ordner öffnen")) { NSWorkspace.shared.open(Paths.plugins) }
    Divider()
    Button(tr("HomePad beenden")) { NSApp.terminate(nil) }.keyboardShortcut("q")
  }
}
