import Cocoa
import WebKit
import CoreLocation

/// Policy: no hardcoded personal coordinates.
/// Use a user-confirmed saved location for flights. On launch, silently detect a
/// city-scale move (or missing setup) and ask once. Never auto-switch. Never poll GPS.
final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate, CLLocationManagerDelegate {
    var window: NSWindow!
    var webView: WKWebView!
    var locationManager: CLLocationManager?
    var lastLocation: CLLocationCoordinate2D?
    var monitor: Any?
    private var didAskThisLaunch = false

    /// City-scale move before we bother asking (same as index.html MOVE_ASK_KM).
    private let moveAskKm = 30.0

    func applicationDidFinishLaunching(_ notification: Notification) {
        let screen = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)

        window = NSWindow(
            contentRect: screen,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isOpaque = true
        window.backgroundColor = .black
        window.level = .screenSaver
        window.collectionBehavior = [.fullScreenPrimary, .canJoinAllSpaces, .stationary]
        window.setFrame(screen, display: true)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        NSCursor.hide()
        CGDisplayHideCursor(CGMainDisplayID())

        let config = WKWebViewConfiguration()
        let prefs = WKWebpagePreferences()
        prefs.allowsContentJavaScript = true
        config.defaultWebpagePreferences = prefs

        webView = WKWebView(frame: window.contentView!.bounds, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        webView.setValue(false, forKey: "drawsBackground")
        window.contentView?.addSubview(webView)

        lastLocation = loadPersistedCoordinate()

        loadPage()
        installExitMonitors()
        // One quiet check after UI is up — ask only if unset or moved.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            self?.checkLocationAndMaybeAsk()
        }
    }

    private func loadPage() {
        let bundle = Bundle.main
        if let url = bundle.url(forResource: "index", withExtension: "html", subdirectory: "Web")
            ?? bundle.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
            return
        }

        let fallback = URL(fileURLWithPath: #file)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("index.html")
        if FileManager.default.fileExists(atPath: fallback.path) {
            webView.loadFileURL(fallback, allowingReadAccessTo: fallback.deletingLastPathComponent())
        }
    }

    private var supportDir: URL {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/OverheadFlights")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var locationFileURL: URL {
        supportDir.appendingPathComponent("location.json")
    }

    private var declinedFileURL: URL {
        supportDir.appendingPathComponent("declined-suggestion.json")
    }

    private func loadPersistedCoordinate() -> CLLocationCoordinate2D? {
        guard
            let data = try? Data(contentsOf: locationFileURL),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let lat = json["lat"] as? Double,
            let lon = json["lon"] as? Double,
            CLLocationCoordinate2DIsValid(CLLocationCoordinate2D(latitude: lat, longitude: lon)),
            !(abs(lat) < 0.0001 && abs(lon) < 0.0001)
        else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    private func persistCoordinate(_ c: CLLocationCoordinate2D) {
        let payload: [String: Any] = [
            "lat": c.latitude,
            "lon": c.longitude,
            "confirmed": true,
            "updatedAt": Date().timeIntervalSince1970,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload) else { return }
        try? data.write(to: locationFileURL, options: .atomic)
    }

    private func loadDeclinedSuggestion() -> CLLocationCoordinate2D? {
        guard
            let data = try? Data(contentsOf: declinedFileURL),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let lat = json["lat"] as? Double,
            let lon = json["lon"] as? Double
        else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    private func saveDeclinedSuggestion(_ c: CLLocationCoordinate2D) {
        let payload: [String: Any] = [
            "lat": c.latitude,
            "lon": c.longitude,
            "at": Date().timeIntervalSince1970,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload) else { return }
        try? data.write(to: declinedFileURL, options: .atomic)
    }

    private func clearDeclinedSuggestion() {
        try? FileManager.default.removeItem(at: declinedFileURL)
    }

    private func kmBetween(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let la = CLLocation(latitude: a.latitude, longitude: a.longitude)
        let lb = CLLocation(latitude: b.latitude, longitude: b.longitude)
        return la.distance(from: lb) / 1000.0
    }

    private func checkLocationAndMaybeAsk() {
        if didAskThisLaunch { return }
        let m = CLLocationManager()
        m.delegate = self
        m.desiredAccuracy = kCLLocationAccuracyKilometer
        locationManager = m

        if m.authorizationStatus == .notDetermined {
            m.requestWhenInUseAuthorization()
            return
        }
        if m.authorizationStatus == .denied || m.authorizationStatus == .restricted {
            return
        }
        m.requestLocation()
    }

    private func askUser(about suggested: CLLocationCoordinate2D, saved: CLLocationCoordinate2D?, movedKm: Double) {
        if didAskThisLaunch { return }
        didAskThisLaunch = true

        if let declined = loadDeclinedSuggestion(),
           kmBetween(declined, suggested) < moveAskKm {
            return
        }

        let hasSaved = saved != nil
        let message: String
        if hasSaved {
            message = String(
                format: "偵測到你可能換地方了（約 %.0f km）。要更新頭頂航班的座標嗎？",
                movedKm
            )
        } else {
            message = "尚未設定座標。要用目前位置查頭頂航班嗎？"
        }

        NSCursor.unhide()
        CGDisplayShowCursor(CGMainDisplayID())

        let alert = NSAlert()
        alert.messageText = "Overhead Flights"
        alert.informativeText = message
        alert.alertStyle = .informational
        alert.addButton(withTitle: "使用目前位置")
        alert.addButton(withTitle: hasSaved ? "維持現在" : "先不要")

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            lastLocation = suggested
            persistCoordinate(suggested)
            clearDeclinedSuggestion()
            injectLocation()
        } else if hasSaved {
            saveDeclinedSuggestion(suggested)
        }

        NSCursor.hide()
        CGDisplayHideCursor(CGMainDisplayID())
    }

    private func injectLocation() {
        guard let c = lastLocation else { return }
        let js = """
        window.__OVERHEAD_FIXED_POS__ = { lat: \(c.latitude), lon: \(c.longitude) };
        if (typeof window.__overheadApplyNativePos === 'function') {
          window.__overheadApplyNativePos();
        }
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    private func installExitMonitors() {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown, .mouseMoved, .scrollWheel]) { [weak self] _ in
            self?.quitSaver()
        }
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { [weak self] event in
            if NSApp.modalWindow != nil { return event }
            self?.quitSaver()
            return nil
        }
    }

    private func quitSaver() {
        if NSApp.modalWindow != nil { return }
        locationManager?.stopUpdatingLocation()
        NSCursor.unhide()
        CGDisplayShowCursor(CGMainDisplayID())
        NSApp.terminate(nil)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        injectLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        if status == .authorizedAlways || status == .authorized {
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        manager.stopUpdatingLocation()

        let suggested = loc.coordinate
        let saved = loadPersistedCoordinate()
        if let saved {
            let moved = kmBetween(saved, suggested)
            if moved < moveAskKm {
                lastLocation = saved
                injectLocation()
                return
            }
            askUser(about: suggested, saved: saved, movedKm: moved)
        } else {
            askUser(about: suggested, saved: nil, movedKm: .infinity)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Keep saved location if any. Stay black if unset. Do not nag.
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
