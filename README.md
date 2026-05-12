# Chrome2Airplay

Chrome2Airplay is a macOS-only Chrome extension that opens the current Chrome tab in a lightweight native WebKit helper with a prominent AirPlay button.

It exists for one workflow: stop opening Safari manually just to AirPlay a video.

![Chrome2Airplay helper showing the AirPlay picker](docs/screenshots/airplay-helper.png)

## How It Works

Chrome extensions cannot directly invoke Safari's AirPlay pipeline. Chrome2Airplay uses Chrome Native Messaging to hand the active tab URL to a local Swift helper. The helper opens the page in a WebKit window and exposes an **AirPlay Video** button that triggers WebKit's native video AirPlay picker.

## Install

1. Build and register the native helper:

   ```sh
   ./scripts/install-native-host.sh
   ```

2. Open `chrome://extensions`.
3. Enable **Developer mode**.
4. Click **Load unpacked** and select:

   ```text
   /Users/theo_primary/Desktop/Chrome2Airplay/extension
   ```

The extension has a fixed development key, so its ID should be:

```text
bpabgkemhnlbdchpaicgoambecabhbdo
```

## Use

Reload the extension at `chrome://extensions` after changing these files.

Click the Chrome2Airplay toolbar button while a tab with video is active. The native helper opens that same URL in a WebKit window with a large AirPlay control in the toolbar. Use that AirPlay control to choose the Apple TV.

When the helper launches, Chrome2Airplay pauses videos in the original Chrome tab.

## Limits

Public macOS APIs do not allow a Chrome extension or helper app to silently force a specific AirPlay target from `AVRoutePickerView`, so the final target choice still happens in Apple's native AirPlay picker.

## Distribution

Create a distributable source package:

```sh
./scripts/package.sh
```

The package is written to `dist/`.

## Detailed Setup

See [docs/INSTALL.md](docs/INSTALL.md) for Chrome Developer Mode and unpacked-extension installation steps.

## License

MIT
