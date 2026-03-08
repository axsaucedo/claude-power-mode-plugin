import AppKit
import QuartzCore

@main
struct PowerModeApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory) // No dock icon
        app.run()
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var overlayWindows: [OverlayWindow] = []
    var effectsController: PowerModeScene?
    var ipcServer: IPCServer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Create one overlay window per screen
        for screen in NSScreen.screens {
            let window = OverlayWindow(frame: screen.frame)
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
            overlayWindows.append(window)
        }

        // Use the main screen (keyboard-focused) for initial sizing
        let mainFrame = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let rootLayers = overlayWindows.map { $0.rootLayer }

        effectsController = PowerModeScene(
            size: CGSize(width: mainFrame.width, height: mainFrame.height),
            layers: rootLayers,
            windows: overlayWindows
        )

        let config = PowerModeConfig.load()
        effectsController?.configure(with: config)

        let socketPath = ProcessInfo.processInfo.environment["POWER_MODE_SOCKET"]
            ?? "/tmp/claude-power-mode.sock"
        ipcServer = IPCServer(socketPath: socketPath) { [weak self] event in
            DispatchQueue.main.async {
                self?.effectsController?.handleEvent(event)
            }
        }
        ipcServer?.start()

        // Listen for screen changes
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil
        )

        let screenInfo = NSScreen.screens.map {
            "\(Int($0.frame.width))x\(Int($0.frame.height))"
        }.joined(separator: ", ")
        NSLog("Power Mode overlay started on \(overlayWindows.count) screen(s): \(screenInfo)")
    }

    @objc private func screensChanged(_ notification: Notification) {
        // Tear down old windows
        for window in overlayWindows {
            window.orderOut(nil)
        }
        overlayWindows.removeAll()

        // Recreate for new screen config
        for screen in NSScreen.screens {
            let window = OverlayWindow(frame: screen.frame)
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
            overlayWindows.append(window)
        }

        let mainFrame = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let rootLayers = overlayWindows.map { $0.rootLayer }
        effectsController?.updateScreens(
            size: CGSize(width: mainFrame.width, height: mainFrame.height),
            layers: rootLayers,
            windows: overlayWindows
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        ipcServer?.stop()
    }
}
