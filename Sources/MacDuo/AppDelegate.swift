import AppKit
import CoreGraphics

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var studio: FusionStudio?
    private var hotKey: EmergencyHotKey?
    private var controller: LidController?
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Diagnostics.geometry.notice("launched, screen recording granted: \(CGPreflightScreenCaptureAccess())")
        let preferences = Preferences.shared
        let controller = LidController(preferences: preferences)
        self.controller = controller
        statusItemController = StatusItemController(controller: controller, preferences: preferences)
        let studio = FusionStudio(controller: controller, preferences: preferences)
        self.studio = studio
        hotKey = EmergencyHotKey { [weak self] in
            self?.controller?.emergencyStop()
            self?.studio?.show()
        }
        studio.hotKeyReady = hotKey?.isRegistered == true
        // Every launch starts in a reviewable, non-capturing state.
        preferences.isEnabled = false
        statusItemController?.onShowStudio = { [weak studio] in studio?.show() }
        controller.start()
        studio.show()
    }

    func applicationWillTerminate(_ notification: Notification) {
        controller?.stop()
    }
}
