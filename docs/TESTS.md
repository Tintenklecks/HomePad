# Testing HomePad

## Mac

Run these commands from the repository root on macOS with Xcode and Swift 6.2 or later.

```sh
swift test -c release -j 5
bash mac/build.sh
codesign --verify --strict --deep dist/HomePad.app
open dist/HomePad.app
```

The Swift suite checks network access, configuration migration, isolated device layouts, plugin approval, bounded commands, forecast parsing, inbox summaries, activity metadata, disabled sources, Home Assistant responses and the shared translation catalog. The build script packages the examples, browser assets and localized permission descriptions.

## Browser checks

With one copy of the app running, install Node.js and Playwright to run the optional browser tests. The application itself does not require Node.js.

```sh
npm install --no-save --package-lock=false playwright
npx playwright install webkit chromium
node Tests/Web/languages.cjs
node Tests/Web/setup.cjs
node Tests/Web/panel.cjs
```

The language suite switches between English, German, French and Italian in WebKit and Chromium. Run `SCREENSHOTS=1 node Tests/Web/languages.cjs` to regenerate the four documentation images from fixed sample data. The setup suite covers local storage, cookie fallback and per-device overrides. The panel suite exercises slideshows, swipes, layout, lists, Docker and place search. The place test requires an internet connection to Open-Meteo. Browser tests intercept settings writes.

## Manual checks

- Check the menu bar, permission dialogs and login item with a local user account. System prompts use the macOS language.
- Verify Mail, Calendar and Reminders previews only on a trusted network. Live Home Assistant and Apple Home require your own server and read-only shortcut.
- On a real iPad, test rotation, adding to the Home Screen, reconnecting after sleep and running Photos for several hours. Browser emulation cannot reproduce the memory constraints or legacy WebKit version of the original iPad.
- Confirm the dashboard is reachable on the approved subnet and the settings port is only accessible on the Mac.
