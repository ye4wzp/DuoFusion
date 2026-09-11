import AppKit
import Metal

@MainActor
enum FusionRenderCheck {
    struct Result {
        let openBrightness: Double
        let closedBrightness: Double
        let differentBytes: Int
    }
    enum Failure: Error { case noGPU, noPicture, renderFailed, imageFailed }

    /// Uses the same Metal pipeline as both preview and desktop, without capturing the screen.
    static func run(outputDirectory: URL?) throws -> Result {
        guard let renderer = DepthRenderer(), let device = MTLCreateSystemDefaultDevice() else { throw Failure.noGPU }
        let size = CGSize(width: 620, height: 388)
        guard let picture = renderer.makePicture(image: FusionSample.image(), screenSize: size, pixelScale: 2) else { throw Failure.noPicture }
        renderer.adopt(picture)
        var outputs: [[UInt8]] = []
        for angle in [125.0, 80, 40] {
            let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm_srgb, width: 1240, height: 776, mipmapped: false)
            descriptor.usage = [.renderTarget, .shaderRead]
            descriptor.storageMode = .shared
            guard let target = device.makeTexture(descriptor: descriptor) else { throw Failure.noGPU }
            let progress = min(1, max(0, (125-angle)/60))
            let gradient = BlurGradient()
            guard renderer.render(corners: DepthGeometry().corners(startAngle: 125, currentAngle: angle, viewingDistanceRatio: 2.7, recession: 1, screenSize: size),
                                  blurStrength: gradient.blurStrength(progress: progress), dimStrength: gradient.dimStrength(progress: progress),
                                  hingeFloor: 0, dimHingeFloor: gradient.dimHingeFloor, dimReach: 0.5,
                                  maxBlurRadius: 60, maxDim: 0.7, outputTexture: target) else { throw Failure.renderFailed }
            var bytes = [UInt8](repeating: 0, count: 1240 * 776 * 4)
            target.getBytes(&bytes, bytesPerRow: 1240 * 4, from: MTLRegionMake2D(0, 0, 1240, 776), mipmapLevel: 0)
            outputs.append(bytes)
            if let directory = outputDirectory {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                let data = Data(bytes)
                guard let provider = CGDataProvider(data: data as CFData),
                      let cg = CGImage(width: 1240, height: 776, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 1240 * 4,
                                       space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
                      let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else { throw Failure.imageFailed }
                try png.write(to: directory.appendingPathComponent("metal-\(Int(angle)).png"))
            }
        }
        func brightness(_ bytes: [UInt8]) -> Double {
            var sum: UInt64 = 0
            for i in stride(from: 0, to: bytes.count, by: 4) { sum += UInt64(bytes[i]) + UInt64(bytes[i+1]) + UInt64(bytes[i+2]) }
            return Double(sum) / Double(bytes.count / 4 * 3)
        }
        return Result(openBrightness: brightness(outputs[0]), closedBrightness: brightness(outputs[2]),
                      differentBytes: zip(outputs[0], outputs[2]).filter { $0 != $1 }.count)
    }
}
