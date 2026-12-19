# Eigenständige HomePad-Plugins

Ein Plugin ist ein kleiner Ordner mit der Endung `.homepadplugin`. Du kannst ihn weitergeben und auf dem Mac hinzufügen, ohne den Server oder die iPad-Seite neu zu bauen. Jede Erweiterung liefert eine Karte. HomePad übernimmt die Aktualisierung, gestaltet den Inhalt und zeigt ihn im Hoch- und Querformat.

## Erstes Plugin ausprobieren

1. Klicke in der Menüleiste auf das Bergsymbol und wähle **Einstellungen und Plugins … → Plugins**.
2. Wähle **Beispiel hinzufügen → Mac-Akku** oder **Kalenderwoche**. Die App kopiert eine eigenständige, bereits kompilierte Erweiterung in den Plugin-Ordner.
3. Mit **Freigeben …** bestätigst du die Ausführung für diese Fassung. Eine Freigabe allein startet das Programm noch nicht.
4. Wähle unter **Widgets** einen Platz, etwa **System → Platz 4**, und dort den Namen der Karte. Alternativ öffne die [lokale Administration](http://127.0.0.1:8788/) neu. Dort kannst du auch das Abrufintervall ändern.
5. Beim nächsten Datenabruf startet HomePad die Erweiterung. Eine neue Karte kann anfangs „Lädt …“ anzeigen.

**Nur vertrauenswürdige Plugins freigeben.** Das Programm erhält die Rechte des angemeldeten Benutzers. Es läuft in einem eigenen Prozess ohne zusätzliche Sandbox. Ein Plugin könnte selbst Dateien verändern oder externe Dienste kontaktieren. Die Freigabe prüft keine Vertrauenswürdigkeit. Wähle nur eigene oder geprüfte Programme, die ausschliesslich Daten lesen. Ausgaben sind im freigegebenen lokalen Netz sichtbar.

## Ein eigenes Widget erstellen

Die Beispiele [Week](../Examples/Week/Week.swift) und [Battery](../Examples/Battery/Battery.swift) funktionieren unabhängig von HomePad. Die Kalenderwoche benötigt Foundation. Das Akkubeispiel nutzt zusätzlich IOKit und liest die internen Stromquellen.

Kopiere ein Beispiel im Projektordner und öffne seine beiden Dateien im Editor.

```sh
cd HomePad
cp -R Examples/Week Examples/MeinWidget
open -a Xcode Examples/MeinWidget/Week.swift Examples/MeinWidget/manifest.json
```

Gib der Erweiterung eine eigene ID und ändere den Titel. Dieses Beispiel verwendet eine Aktualisierung pro Minute.

```json
{
  "api": 1,
  "id": "mein-widget",
  "title": "Mein Widget",
  "interval": 60
}
```

Ersetze den Inhalt der Swift-Datei durch deine Datenabfrage. Ein eigenständiges Beispiel für die lokale Zeitzone sieht so aus.

```swift
import Foundation

let zone = TimeZone.current
let rows = [["Zeitzone", zone.abbreviation() ?? "–"],
            ["UTC-Abstand", String(zone.secondsFromGMT() / 60) + " min"]]
FileHandle.standardOutput.write(try JSONEncoder().encode(["rows": rows]))
```

Baue nur das Plugin, teste die Ausgabe und kopiere den fertigen Ordner ins lokale Plugin-Verzeichnis. Das Hilfsskript benötigt die Swift-Werkzeuge und überschreibt keine bestehende Ausgabe.

```sh
bash mac/plugin.sh Examples/MeinWidget
dist/Plugins/MeinWidget.homepadplugin/widget
open dist/Plugins
open "$HOME/Library/Application Support/HomePad/Plugins"
```

Ziehe den Ordner `MeinWidget.homepadplugin` in den zweiten Ordner. Klicke in den Einstellungen unter **Plugins** auf **Neu laden**. Anschliessend freigeben und einem Platz zuweisen.

## Vertrag der Version 1

| Teil | Vorgabe |
| --- | --- |
| Verzeichnis | Direkt unter `~/Library/Application Support/HomePad/Plugins`. Der Name endet auf `.homepadplugin`. |
| manifest.json | Bis 4096 Bytes. UTF-8. Die Zahl `api` ist 1. Der Titel besteht aus 1 bis 20 Zeichen. |
| id | 2 bis 40 Zeichen. Beginnt mit a–z, danach Kleinbuchstaben a–z, Ziffern und Bindestriche. Eindeutig unter allen Widgets. Die Namen constructor und prototype sind reserviert. |
| interval | 30 bis 86400 ganze Sekunden. Die Administration kann diesen Startwert überschreiben. |
| widget | Ausführbare Datei bis 32 MiB. Ordner und beide Dateien dürfen keine symbolischen Links sein. |
| Aufruf | Keine Argumente. Arbeitsordner ist das Plugin-Verzeichnis. Minimale Umgebung, kein interaktiver Eingang. Kein Shell-Aufruf durch HomePad. |
| Antwort | Exitcode 0, ein JSON-Objekt in UTF-8 auf stdout, maximal 8192 Bytes. Kein zusätzlicher Logtext. |
| Grenzen | Fünf Sekunden pro Aufruf. HomePad beendet den direkten Prozess bei Überschreitung. Keine Hintergrundprozesse starten. |
| Zeilen | `{"rows":[["Name","Wert"],["Stand","Heute"]]}` mit 1 bis 4 Paaren aus Zeichenketten. Bezeichnung bis 20, Wert bis 18 Zeichen. Kurze Werte passen besser auf schmale Karten. |
| Hinweis | Alternativ `{"note":"Der Sensor ist ausgeschaltet."}` mit 1 bis 96 Zeichen. |
| Fehler | Ungültiges JSON, Prozessfehler und Zeitüberschreitungen ergeben einen allgemeinen Hinweis. Keine Rohfehler oder Pfade werden vom Server an das Panel weitergereicht. |

Das Panel setzt Text als Textknoten ein. HTML, CSS und JavaScript eines Plugins gelangen nicht als ausführbarer Inhalt in die Oberfläche. Sensible Inhalte in Zeilen oder Hinweisen kann HomePad nicht automatisch erkennen. API-Schlüssel und private Inhalte dürfen niemals in der Ausgabe stehen.

## Aktualisieren und entfernen

Die App speichert Freigaben separat von der Web-Konfiguration anhand eines SHA-256-Fingerabdrucks aus Manifest und Programmdatei. Bei einer Änderung wird die Ausführung dieser Fassung bis zur erneuten Freigabe blockiert. Das gilt für die beiden geprüften Dateien. Externe Abhängigkeiten werden nicht erfasst. Nutze eigenständige Programme ohne nachgeladene Skripte.

Zum Aktualisieren das Plugin deaktivieren, durch die neue Version ersetzen, **Neu laden**, erneut freigeben und den Platz wieder auswählen. Zum Entfernen deaktivieren und den Plugin-Ordner aus dem Verzeichnis verschieben. Beim Neuladen fallen Plätze mit fehlenden Plugins auf ihre Standardkarte zurück. Bereits laufende Abfragen können noch zu Ende laufen. Die App verwirft deren Ergebnisse nach der Änderung.
