# Install Chrome2Airplay

Chrome2Airplay is installed as an unpacked Chrome extension plus a local macOS native messaging helper.

## Requirements

- macOS 13 or newer
- Google Chrome
- Xcode Command Line Tools with Swift available

Check Swift:

```sh
swift --version
```

## 1. Clone

```sh
git clone https://github.com/theos2node/Chrome2Airplay.git
cd Chrome2Airplay
```

## 2. Install the Native Helper

```sh
./scripts/install-native-host.sh
```

This builds the Swift helper and registers Chrome's native messaging manifest at:

```text
~/Library/Application Support/Google/Chrome/NativeMessagingHosts/com.chrome2airplay.host.json
```

## 3. Enable Developer Mode in Chrome

1. Open Google Chrome.
2. Go to `chrome://extensions`.
3. Turn on **Developer mode** in the top-right corner.
4. Click **Load unpacked**.
5. Select the `extension` folder inside this project.

For example:

```text
/Users/you/path/to/Chrome2Airplay/extension
```

## 4. Use

1. Open a video page in Chrome.
2. Click the Chrome2Airplay toolbar button.
3. The page opens in the native WebKit helper window.
4. Start the video in the helper window if it is not already playing.
5. Click **AirPlay Video**.
6. Choose your Apple TV or AirPlay device.

When the helper opens, Chrome2Airplay also pauses video elements in the original Chrome tab.

## Notes

Chrome extensions cannot directly access Safari's AirPlay pipeline. Chrome2Airplay uses a local macOS helper with WebKit so the website can use Apple's native video AirPlay picker.

