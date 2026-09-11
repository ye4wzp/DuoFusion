import AppKit

@main
@MainActor
enum MacDuoMain {
    /// `NSApplication.delegate` is weak, so the delegate needs an owner that
    /// outlives the launch scope.
    private static var delegate: AppDelegate?

    static func main() {
        let application = NSApplication.shared
        if CommandLine.arguments.contains("--render-check") {
            do {
                let directory = URL(fileURLWithPath: CommandLine.arguments.last!)
                let result = try FusionRenderCheck.run(outputDirectory: directory)
                print("Metal render passed: open=\(result.openBrightness), closed=\(result.closedBrightness), changedBytes=\(result.differentBytes)")
                return
            } catch { print("Metal render failed: \(error)"); exit(1) }
        }
        let delegate = AppDelegate()
        Self.delegate = delegate
        application.delegate = delegate
        application.setActivationPolicy(.accessory)
        application.run()
    }
}
