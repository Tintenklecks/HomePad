import SwiftUI

struct PluginSettings: View {
  let dashboard: Dashboard
  @State private var candidate: Plugin?
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Button(tr("Plugin-Ordner"), systemImage: "folder") {
          NSWorkspace.shared.open(Paths.plugins)
        }
        Button(tr("Neu laden"), systemImage: "arrow.clockwise") { dashboard.reload() }
        Spacer()
        Menu(tr("Beispiel hinzufügen")) {
          Button(tr("Kalenderwoche")) { example("Week") }
            .disabled(dashboard.plugins.contains { $0.id == "calendar-week" })
          Button(tr("Mac-Akku")) { example("Battery") }
            .disabled(dashboard.plugins.contains { $0.id == "mac-battery" })
        }
      }
      Text(
        tr(
          "Kopiere ein .homepadplugin in den Ordner und lade die Liste neu. Aktiviere nur Programme, denen du vertraust. Wähle anschliessend unter Widgets einen Platz."
        )
      ).foregroundStyle(.secondary)
      List {
        ForEach(dashboard.plugins) { plugin in
          HStack {
            Image(systemName: "puzzlepiece.extension.fill").foregroundStyle(.teal)
            VStack(alignment: .leading) {
              Text(tr(plugin.metadata.title)).font(.headline)
              Text(plugin.directory.lastPathComponent).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if dashboard.isEnabled(plugin) {
              Button(tr("Deaktivieren")) { set(plugin, false) }
            } else {
              Button(tr("Freigeben …")) { candidate = plugin }
            }
          }.padding(.vertical, 6)
        }
        ForEach(dashboard.rejected, id: \.self) { name in
          Text(tr("Ungültig oder doppelt · ") + name)
        }
      }.overlay {
        if dashboard.plugins.isEmpty && dashboard.rejected.isEmpty {
          ContentUnavailableView(
            tr("Noch keine Plugins"), systemImage: "puzzlepiece.extension",
            description: Text(tr("Probiere die Kalenderwoche als erstes Plugin aus.")))
        }
      }
    }.padding(20)
      .onAppear { dashboard.reload() }
      .alert(item: $candidate) { plugin in
        Alert(
          title: Text(tr("„%@“ freigeben?", tr(plugin.metadata.title))),
          message: Text(
            tr(
              "Das externe Programm läuft mit deinen Benutzerrechten, sobald es einem Widget zugewiesen ist. Es kann auch auf Dateien und Netzwerk zugreifen.\n\n%@",
              plugin.directory.path)
          ), primaryButton: .default(Text(tr("Freigeben"))) { set(plugin, true) },
          secondaryButton: .cancel(Text(tr("Abbrechen"))))
      }
  }
  func set(_ plugin: Plugin, _ on: Bool) {
    do {
      try dashboard.enable(plugin, on)
      dashboard.message =
        on ? tr("Freigegeben. Unter Widgets einen Platz wählen.") : tr("Plugin deaktiviert.")
    } catch { dashboard.message = tr("Bitte Plugins neu laden und erneut prüfen.") }
  }
  func example(_ name: String) {
    do {
      guard let url = Bundle.main.url(forResource: name, withExtension: "homepadplugin") else {
        throw Failure.unavailable
      }
      try FileManager.default.copyItem(
        at: url, to: Paths.plugins.appending(path: url.lastPathComponent))
      dashboard.reload()
      dashboard.message = tr("Beispiel hinzugefügt. Noch nicht freigegeben.")
    } catch { dashboard.message = tr("Beispiel konnte nicht hinzugefügt werden.") }
  }
}
