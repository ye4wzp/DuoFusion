import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class FusionStudio {
    private var window: NSWindow?
    let controller: LidController
    let preferences: Preferences
    var hotKeyReady = false

    init(controller: LidController, preferences: Preferences) {
        self.controller = controller
        self.preferences = preferences
    }

    func show() {
        if window == nil {
            let root = FusionStudioView(controller: controller, preferences: preferences, hotKeyReady: hotKeyReady)
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1020, height: 720),
                                  styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            window.title = "Duo Fusion · 朋友测试版"
            window.contentView = NSHostingView(rootView: root)
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct FusionStudioView: View {
    @ObservedObject var controller: LidController
    @ObservedObject var preferences: Preferences
    let hotKeyReady: Bool
    @State private var angle = 65.0
    @State private var followsSensor = false
    @State private var compareOriginal = false
    @State private var image = FusionSample.image()
    @State private var hasPermission = CGPreflightScreenCaptureAccess()
    @State private var permissionMessage = ""

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("DUO FUSION").font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(.teal)
                        Text("让桌面随开合呼吸").font(.system(size: 27, weight: .semibold))
                    }
                    Spacer()
                    Text("测试版 0.2.1").font(.caption).foregroundStyle(.secondary)
                }
                Text("先在窗口中调整，再测试实时桌面效果。")
                    .foregroundStyle(.secondary)
                FusionCanvas(image: image,
                             angle: compareOriginal ? preferences.thresholdAngle : (followsSensor ? controller.currentAngle : angle),
                             preferences: preferences)
                    .frame(width: 620, height: 388)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.12)))
                HStack {
                    Text(compareOriginal ? "原图对比" : String(format: "模拟角度 %.1f°", followsSensor ? controller.currentAngle : angle))
                        .monospacedDigit()
                    Spacer()
                    Toggle("跟随真实铰链", isOn: $followsSensor).toggleStyle(.switch).controlSize(.small)
                        .disabled(!controller.isSensorAvailable)
                }
                Slider(value: $angle, in: 5...135).disabled(followsSensor || compareOriginal)
                    .accessibilityLabel("模拟角度")
                HStack {
                    Button("导入图片") { importImage() }
                    Toggle("原图对比", isOn: $compareOriginal).toggleStyle(.button)
                    Spacer()
                    Text("窗口预览无需录屏权限").font(.caption).foregroundStyle(.secondary)
                }
                Text("效果只改变显示画面；实时覆盖期间，点击仍落在原来的桌面坐标。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(26)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("设备与校准").font(.headline)
                    HStack(alignment: .firstTextBaseline) {
                        Text(String(format: "%.2f°", controller.currentAngle)).font(.system(size: 32, weight: .medium, design: .rounded)).monospacedDigit()
                        Spacer()
                        Image(systemName: controller.isSensorAvailable ? "checkmark.circle.fill" : "exclamationmark.circle").foregroundStyle(controller.isSensorAvailable ? .green : .orange)
                    }
                    Text(controller.sensorResolution).font(.caption).foregroundStyle(.secondary)
                    Button("将当前展开位置设为终点") { controller.calibrate() }
                        .disabled(!controller.isSensorAvailable || controller.isPreviewing)
                    Text(String(format: "效果起点 %.1f° · 留出 4° 缓冲", preferences.thresholdAngle)).font(.caption).foregroundStyle(.secondary)
                    Divider()
                    Text("效果强度").font(.headline)
                    control("模糊", value: $preferences.maxBlurRadius, range: 10...160)
                    control("渐暗", value: $preferences.maxDim, range: 0...1)
                    control("后仰", value: $preferences.recession, range: 0...3)
                    control("观察距离", value: $preferences.viewingDistance, range: 1...6)
                    Divider()
                    Text("实时桌面测试").font(.headline)
                    Label(hasPermission ? "屏幕录制已授权" : "尚未授权屏幕录制", systemImage: hasPermission ? "checkmark.shield" : "lock")
                        .font(.caption)
                    if !hasPermission {
                        Button("申请屏幕录制权限") {
                            hasPermission = CGRequestScreenCaptureAccess()
                            permissionMessage = "如系统要求，请在隐私设置中允许 Duo Fusion，然后退出并重新打开。"
                        }
                    }
                    Button("打开录屏权限设置") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_ScreenCapture") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    Button(controller.isPreviewing ? "实时预览中…" : "测试 8 秒实时效果") {
                        controller.runPreview()
                    }.disabled(!hasPermission || !hotKeyReady || controller.isPreviewing)
                    Toggle("随实际合盖启用", isOn: $preferences.isEnabled)
                        .disabled(!hasPermission || !hotKeyReady || !controller.isSensorAvailable)
                    Button("立即停止 · ⌘⇧Esc", role: .destructive) { controller.emergencyStop() }
                    Text(hotKeyReady ? "紧急停止快捷键已就绪" : "快捷键注册失败，实时功能暂不可用")
                        .font(.caption).foregroundStyle(hotKeyReady ? Color.secondary : Color.red)
                    Text(controller.statusMessage).font(.caption).fixedSize(horizontal: false, vertical: true)
                    if !permissionMessage.isEmpty { Text(permissionMessage).font(.caption).foregroundStyle(.orange) }
                    Divider()
                    HStack {
                        Button("退出应用") { NSApp.terminate(nil) }
                        Spacer()
                        Text("0.2.1 · 测试版").font(.caption2).foregroundStyle(.secondary)
                    }
                    Text("基于 Makito / Mac Duo（Apache-2.0）。校准与测试流程参考 MacBook-Duo 思路，独立实现。")
                        .font(.caption2).foregroundStyle(.secondary)
                }.padding(22)
            }.frame(width: 346)
        }
        .frame(width: 1020, height: 720)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            hasPermission = CGPreflightScreenCaptureAccess()
        }
    }

    private func control(_ name: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack { Text(name); Spacer(); Text(String(format: "%.2f", value.wrappedValue)).foregroundStyle(.secondary).monospacedDigit() }
            Slider(value: value, in: range).accessibilityLabel(name)
        }.font(.caption)
    }

    private func importImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .heic, .tiff]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url, let loaded = NSImage(contentsOf: url),
           let cg = loaded.cgImage(forProposedRect: nil, context: nil, hints: nil) { image = cg }
    }
}

struct FusionCanvas: NSViewRepresentable {
    let image: CGImage
    let angle: Double
    @ObservedObject var preferences: Preferences
    func makeNSView(context: Context) -> FusionMetalView { FusionMetalView() }
    func updateNSView(_ view: FusionMetalView, context: Context) {
        view.update(image: image, angle: angle, preferences: preferences)
    }
}

@MainActor
final class FusionMetalView: NSView {
    private let renderer = DepthRenderer()
    private var lastImage: CGImage?
    private var lastRenderParameters: [Double] = []
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = renderer?.makeLayer()
        layer?.contentsScale = 2
    }
    required init?(coder: NSCoder) { fatalError("not used") }
    func update(image: CGImage, angle: Double, preferences: Preferences) {
        guard let renderer else { return }
        let parameters = [angle, preferences.thresholdAngle, preferences.blurSpan,
            preferences.viewingDistance, preferences.recession, preferences.blurEvenness,
            preferences.dimReach, preferences.maxBlurRadius, preferences.maxDim]
        guard lastImage !== image || parameters != lastRenderParameters else { return }
        let size = CGSize(width: 620, height: 388)
        if lastImage !== image {
            guard let picture = renderer.makePicture(image: image, screenSize: size, pixelScale: 2) else { return }
            renderer.adopt(picture)
            lastImage = image
        }
        let progress = max(0, min(1, (preferences.thresholdAngle - angle) / max(1, preferences.blurSpan)))
        let gradient = BlurGradient()
        let rendered = renderer.render(corners: DepthGeometry().corners(startAngle: preferences.thresholdAngle, currentAngle: angle,
                        viewingDistanceRatio: preferences.viewingDistance, recession: preferences.recession, screenSize: size),
                        blurStrength: gradient.blurStrength(progress: progress), dimStrength: gradient.dimStrength(progress: progress),
                        hingeFloor: preferences.blurEvenness, dimHingeFloor: gradient.dimHingeFloor,
                        dimReach: preferences.dimReach, maxBlurRadius: preferences.maxBlurRadius * 0.45, maxDim: preferences.maxDim)
        if rendered { lastRenderParameters = parameters }
    }
}

@MainActor
enum FusionSample {
    static func image() -> CGImage {
        let image = NSImage(size: NSSize(width: 1240, height: 776))
        image.lockFocus()
        NSGradient(starting: NSColor(red: 0.03, green: 0.13, blue: 0.22, alpha: 1),
                   ending: NSColor(red: 0.12, green: 0.42, blue: 0.43, alpha: 1))!.draw(in: NSRect(x: 0, y: 0, width: 1240, height: 776), angle: 35)
        for row in 0..<3 {
            for col in 0..<4 {
                let rect = NSRect(x: 65 + col * 282, y: 65 + row * 156, width: 258, height: 132)
                NSColor.white.withAlphaComponent(0.10 + Double(row) * 0.035).setFill()
                NSBezierPath(roundedRect: rect, xRadius: 18, yRadius: 18).fill()
                NSString(string: ["Ideas", "Design", "Build", "Explore"][col]).draw(at: NSPoint(x: rect.minX + 20, y: rect.minY + 25),
                    withAttributes: [.font: NSFont.systemFont(ofSize: 24, weight: .medium), .foregroundColor: NSColor.white])
            }
        }
        NSString(string: "Duo Fusion").draw(at: NSPoint(x: 65, y: 632), withAttributes: [.font: NSFont.systemFont(ofSize: 68, weight: .semibold), .foregroundColor: NSColor.white])
        NSString(string: "A little depth. A natural movement.").draw(at: NSPoint(x: 68, y: 585), withAttributes: [.font: NSFont.systemFont(ofSize: 27), .foregroundColor: NSColor.white.withAlphaComponent(0.72)])
        image.unlockFocus()
        return image.cgImage(forProposedRect: nil, context: nil, hints: nil)!
    }
}
