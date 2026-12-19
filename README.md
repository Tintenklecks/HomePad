**English** · [Deutsch](docs/README.de.md) · [Français](docs/README.fr.md) · [Italiano](docs/README.it.md)

# HomePad

Turn an iPad into a dashboard for your Mac. HomePad runs in the macOS menu bar and serves a touch-friendly page on your home network. Open it in Safari to check today’s agenda, follow a build, see which containers are running or leave a photo slideshow on the desk.

![Today in landscape with weather, calendar, system usage and Git widgets](docs/Heute.png)

The Mac app includes the server, web settings, dashboard and two sample plugins. You do not need a separate server, Docker or an iPad app. The dashboard uses ES5 and local assets to support older browsers. Physical first-generation iPad testing is still pending.

## Build and run

Use macOS 14 or later and Xcode with Swift 6.2 or later. The first build needs an internet connection to fetch Swift packages. The build has been tested on Apple silicon.

```sh
git clone https://github.com/Tintenklecks/HomePad.git
cd HomePad
swift test -c release -j 5
bash mac/build.sh
open dist/HomePad.app
```

The script builds a locally signed app for your Mac. It is not notarized. For regular use, quit HomePad and copy `dist/HomePad.app` into your Applications folder. Run just one copy at a time. You can also open `Package.swift` in Xcode. Use the build script to package the web assets, permission descriptions and sample plugins.

## Connect an iPad

1. Click the mountain icon in the Mac menu bar and choose **Settings & Plugins…**. Check the [dashboard on the Mac](http://127.0.0.1:8787/) first.
2. Under **HomePad**, enable sharing for the private address shown on your trusted home network. Review **Access** before sharing. Keep the Mac awake and connected.
3. Connect the iPad to the same network. Open the address shown by HomePad in Safari. If the Mac’s `.local` name fails, use the displayed IP address with port `8787`.
4. Choose **Add to Home Screen** in Safari for a standalone view. Closing the Mac settings window keeps the server running. Choose **Quit HomePad** to stop it.

**Network privacy.** Anyone on the allowed subnet can read the dashboard over unencrypted HTTP without a login. This includes enabled widgets, shared photos, container names, listening ports and any previews you choose to share. A device can request enabled widgets even when they are absent from the default layout. Use a trusted network, turn sharing off before travelling and never forward port 8787 to the internet.

## Choose your language and layout

English is the default. English, German, French and Italian are available independently on each surface.

| Where | Language and settings |
| --- | --- |
| Mac | **Settings & Plugins… → HomePad → Language**. Use **Widgets** for the default layout and **Access** for permissions. |
| iPad | **Customize → Language → Save**. Set a start screen, rotation and up to 17 widget slots for this browser. Tap the photo first if the frame is full screen. |
| [Web settings on the Mac](http://127.0.0.1:8788/) | Choose the language in the top right before editing. Set theme, photos, weather, widget defaults and refresh intervals for all panels. Reload before saving if you changed the same settings in the app. |

The dashboard remembers preferences per browser and address using local storage, with a cookie fallback. Use the same address each time. Source content such as SRF articles, personal titles and third-party plugin output stays in its original language. macOS controls the language of system permission prompts.

## Explore the dashboard

![Development in dark mode with coding assistants, Git, Xcode and test results](docs/Development.png)

| System in portrait | Per-device settings |
| --- | --- |
| ![Mac, network, services and Docker](docs/Hochformat.png) | ![Language, rotation and widget selection](docs/Customize.png) |

All screenshots use sample data.

- **Today** shows a clock, local weather and three widgets. Select a place or postal code under **Weather location**. Tap the weather to explore seven days of hourly conditions. The SRF widget opens headlines and available article text.
- **Development** shows recent Codex, Claude Code and Antigravity/Gemini activity alongside Git, Xcode and tests. Activity is estimated from local files changed in the last 15 minutes. Git checks the first two levels of `~/Projects` and `~/Swift Projects`. Xcode reads local build logs and test bundles.
- **System** shows CPU, RAM, disk, network totals and listening ports. Tap Docker for container statistics. Docker Desktop needs to be running with its local socket at `~/.docker/run/docker.sock` and CLI at `/usr/local/bin/docker`.
- **Home** combines optional smart home readings, a G-code file count from `~/3D-Models`, Markdown counts from a selected Obsidian vault and your agenda.
- **Photos** starts a slideshow. Swipe left to advance and tap to reveal **Fit photo** and **Fill frame**. Opening Photos manually pauses screen rotation. For a permanent frame, choose Photos as the start screen and turn rotation off. Disable **Restore the photo frame in this tab** to return to your chosen start screen on reload.
- **Clock** fills the display with the time and date. Use **Auto** or **Pause** to control screen rotation and the sun or moon button to switch themes.

## Optional data sources

Open **Access** on the Mac to configure these sources. Turning a source off in HomePad stops queries. To revoke macOS permissions, use **System Settings → Privacy & Security**.

| Source | What to enable |
| --- | --- |
| Calendar, Reminders and Apple Mail | Request calendar and reminders access separately. Allow Mail automation and keep Mail open for updates. Previews of event titles, reminder titles, unread subjects and coding sessions are separate opt-ins. |
| Apple Home | Create a read-only shortcut named `HomePad Status` in Shortcuts. Read an accessory and return a number, temperature or On/Off as text. Run it once to grant access, then choose **Test & enable**. HomePad runs the shortcut periodically. |
| Home Assistant | Enter the server origin without a path and a long-lived access token. Prefer HTTPS. HTTP sends the token in clear text. The Mac stores the token in Keychain and requests `GET /api/states` to count active lights, switches and unavailable entities. Remove the local token in HomePad and revoke it in Home Assistant when no longer needed. |
| Photos | Open the shared folder, add JPEG or PNG images and select **Shared folder** in web settings. HomePad serves resized copies of up to 100 files. The Photos library stays private. |
| Plugins | Under **Plugins → Add example**, try **Week number** or **Mac battery**. Allow the plugin and assign a widget slot. Plugins run with your account privileges and can access files and the network. Only allow trusted code. See the [plugin guide in German](docs/PLUGINS.md). |

Settings, permissions, approved plugin fingerprints and shared files live in `~/Library/Application Support/HomePad`. The Mac requests forecasts and location searches from [Open-Meteo](https://open-meteo.com/en/docs) and news from [SRF](https://www.srf.ch/news/bnf/rss/1646). Disable weather and remove news widgets from your layouts to avoid these routine requests.

## Troubleshooting

- **No sharing address** — HomePad currently checks `en0` for a private IPv4 address with a /24 subnet mask. Confirm the interface, firewall and Wi-Fi client isolation. A changed IP requires confirmation in the Mac app.
- **Dashboard works but settings do not open on the iPad** — port `8788` is intentionally limited to the Mac. Use **Customize** on the iPad.
- **Missing widgets** — check the source app, permissions and plugin approval. Reapprove changed plugins. Check for a second HomePad process if the ports are busy.

See [testing and compatibility](docs/TESTS.md) for reproducible checks and remaining hardware tests.
