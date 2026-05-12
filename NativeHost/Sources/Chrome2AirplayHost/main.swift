import AppKit
import AVKit
import Foundation
import WebKit

struct Request: Codable {
    let action: String
    let pageUrl: String?
    let title: String?
    let mediaUrl: String?
    let posterUrl: String?
    let source: String?
}

struct Response: Codable {
    let ok: Bool
    let detail: String?
    let error: String?
}

if CommandLine.arguments.count >= 3, CommandLine.arguments[1] == "--player" {
    do {
        let data = Data(base64Encoded: CommandLine.arguments[2]) ?? Data()
        let request = try JSONDecoder().decode(Request.self, from: data)
        let playerApplication = PlayerApplication(request: request)
        playerApplication.run()
    } catch {
        fputs("Chrome2Airplay player failed: \(error)\n", stderr)
        exit(1)
    }
} else {
    NativeMessagingHost().run()
}

final class NativeMessagingHost {
    func run() {
        do {
            let request = try readRequest()
            guard request.action == "openPage" || request.action == "play" else {
                try writeResponse(Response(ok: false, detail: nil, error: "Unsupported action."))
                return
            }

            try launchPlayer(with: request)
            try writeResponse(Response(ok: true, detail: "Opened AirPlay helper.", error: nil))
        } catch {
            try? writeResponse(Response(ok: false, detail: nil, error: error.localizedDescription))
        }
    }

    private func readRequest() throws -> Request {
        let input = FileHandle.standardInput
        let lengthData = input.readData(ofLength: 4)
        guard lengthData.count == 4 else {
            throw HostError.invalidMessageLength
        }

        let length = lengthData.withUnsafeBytes { rawBuffer -> UInt32 in
            rawBuffer.load(as: UInt32.self).littleEndian
        }

        guard length > 0, length < 1_048_576 else {
            throw HostError.invalidMessageLength
        }

        let messageData = input.readData(ofLength: Int(length))
        guard messageData.count == Int(length) else {
            throw HostError.truncatedMessage
        }

        return try JSONDecoder().decode(Request.self, from: messageData)
    }

    private func writeResponse(_ response: Response) throws {
        let data = try JSONEncoder().encode(response)
        var length = UInt32(data.count).littleEndian
        let lengthData = Data(bytes: &length, count: 4)
        FileHandle.standardOutput.write(lengthData)
        FileHandle.standardOutput.write(data)
    }

    private func launchPlayer(with request: Request) throws {
        let data = try JSONEncoder().encode(request)
        let encoded = data.base64EncodedString()

        let process = Process()
        process.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
        process.arguments = ["--player", encoded]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.standardError
        try process.run()
    }
}

enum HostError: LocalizedError {
    case invalidMessageLength
    case truncatedMessage

    var errorDescription: String? {
        switch self {
        case .invalidMessageLength:
            return "Chrome sent an invalid native message length."
        case .truncatedMessage:
            return "Chrome sent a truncated native message."
        }
    }
}

final class PlayerApplication: NSObject, NSApplicationDelegate, WKNavigationDelegate {
    private let request: Request
    private var window: NSWindow?
    private weak var webView: WKWebView?
    private weak var statusLabel: NSTextField?

    init(request: Request) {
        self.request = request
    }

    func run() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        app.delegate = self
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildWindow()
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func buildWindow() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 980, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = request.title?.isEmpty == false ? request.title! : "Chrome2Airplay"
        window.center()

        let container = NSView()
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

        let toolbar = NSVisualEffectView()
        toolbar.material = .headerView
        toolbar.blendingMode = .withinWindow
        toolbar.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = NSTextField(labelWithString: window.title)
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.font = .systemFont(ofSize: 13, weight: .medium)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        let airPlayButton = NSButton(title: "AirPlay Video", target: self, action: #selector(showAirPlayPicker))
        airPlayButton.bezelStyle = .rounded
        airPlayButton.controlSize = .large
        airPlayButton.font = .systemFont(ofSize: 16, weight: .semibold)
        airPlayButton.translatesAutoresizingMaskIntoConstraints = false

        let statusLabel = NSTextField(labelWithString: "Start the video, then click AirPlay Video.")
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.alignment = .right
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        toolbar.addSubview(titleLabel)
        toolbar.addSubview(statusLabel)
        toolbar.addSubview(airPlayButton)

        let content = makePlaybackView()
        content.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(toolbar)
        container.addSubview(content)
        window.contentView = container

        NSLayoutConstraint.activate([
            toolbar.topAnchor.constraint(equalTo: container.topAnchor),
            toolbar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            toolbar.heightAnchor.constraint(equalToConstant: 76),

            airPlayButton.trailingAnchor.constraint(equalTo: toolbar.trailingAnchor, constant: -18),
            airPlayButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            airPlayButton.widthAnchor.constraint(equalToConstant: 150),
            airPlayButton.heightAnchor.constraint(equalToConstant: 42),

            titleLabel.leadingAnchor.constraint(equalTo: toolbar.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: statusLabel.leadingAnchor, constant: -18),
            titleLabel.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),

            statusLabel.trailingAnchor.constraint(equalTo: airPlayButton.leadingAnchor, constant: -14),
            statusLabel.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            statusLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 260),

            content.topAnchor.constraint(equalTo: toolbar.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            content.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        self.window = window
        self.statusLabel = statusLabel
        window.makeKeyAndOrderFront(nil)
    }

    @objc private func showAirPlayPicker() {
        guard let webView else {
            statusLabel?.stringValue = "No web video is loaded."
            return
        }

        let script = """
        (() => {
          const videos = Array.from(document.querySelectorAll('video'))
            .filter((video) => video.offsetWidth > 0 && video.offsetHeight > 0)
            .sort((a, b) => {
              const aPlaying = a.paused ? 0 : 1000000000;
              const bPlaying = b.paused ? 0 : 1000000000;
              return (bPlaying + b.offsetWidth * b.offsetHeight) - (aPlaying + a.offsetWidth * a.offsetHeight);
            });
          const video = videos[0];
          if (!video) {
            return { ok: false, message: 'No visible video found. Start playback in the page first.' };
          }
          if (typeof video.webkitShowPlaybackTargetPicker !== 'function') {
            return { ok: false, message: 'This video does not expose the WebKit AirPlay picker.' };
          }
          video.webkitShowPlaybackTargetPicker();
          return { ok: true, message: 'Choose an AirPlay device.' };
        })();
        """

        webView.evaluateJavaScript(script) { [weak self] result, error in
            DispatchQueue.main.async {
                if let error {
                    self?.statusLabel?.stringValue = error.localizedDescription
                    return
                }

                if let dictionary = result as? [String: Any],
                   let message = dictionary["message"] as? String {
                    self?.statusLabel?.stringValue = message
                } else {
                    self?.statusLabel?.stringValue = "AirPlay picker requested."
                }
            }
        }
    }

    private func makePlaybackView() -> NSView {
        if let mediaUrl = request.mediaUrl,
           let url = URL(string: mediaUrl),
           shouldOpenInAVPlayer(url) {
            let player = AVPlayer(url: url)
            let playerView = AVPlayerView()
            playerView.controlsStyle = .floating
            playerView.player = player
            player.play()
            return playerView
        }

        let webView = WKWebView(frame: .zero, configuration: webConfiguration())
        webView.navigationDelegate = self
        self.webView = webView

        if let pageUrl = request.pageUrl, let url = URL(string: pageUrl) {
            webView.load(URLRequest(url: url))
        } else if let mediaUrl = request.mediaUrl, let url = URL(string: mediaUrl) {
            webView.load(URLRequest(url: url))
        }

        return webView
    }

    private func webConfiguration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        return configuration
    }

    private func shouldOpenInAVPlayer(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), ["http", "https", "file"].contains(scheme) else {
            return false
        }

        if request.source == "video" {
            return true
        }

        let path = url.path.lowercased()
        return [".mp4", ".m4v", ".mov", ".m3u8", ".mp3", ".aac"].contains { path.hasSuffix($0) }
    }
}
