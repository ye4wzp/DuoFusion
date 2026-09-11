import XCTest
import AppKit
import Metal
@testable import MacDuo

final class FusionTests: XCTestCase {
    func testCalibrationRejectsInvalidAndNearlyClosedLid() {
        for value in [Double.nan, .infinity, -.infinity, -1, 0, 29.9, 136] {
            XCTAssertNil(FusionPolicy.calibratedStart(angle: value))
        }
        XCTAssertEqual(FusionPolicy.calibratedStart(angle: 129.6)!, 125.6, accuracy: 0.001)
        XCTAssertEqual(FusionPolicy.calibratedStart(angle: 30), 26)
    }

    func testDisabledSuspendedUnpermittedCaptureNeverRuns() {
        for running in [false, true] { for enabled in [false, true] {
            for preview in [false, true] { for suspended in [false, true] { for permission in [false, true] {
                let result = FusionPolicy.canCapture(running: running, enabled: enabled, preview: preview, suspended: suspended, permission: permission)
                if !running || suspended || !permission || (!enabled && !preview) { XCTAssertFalse(result) }
            } } }
        } }
        XCTAssertTrue(FusionPolicy.canCapture(running: true, enabled: false, preview: true, suspended: false, permission: true))
    }

    func testPredictionIsClosingOnlyAndBounded() {
        XCTAssertEqual(FusionPolicy.predictedAngle(raw: 80, velocity: -1000, latency: 0.16), 76)
        XCTAssertEqual(FusionPolicy.predictedAngle(raw: 80, velocity: 1000, latency: 0.16), 80)
        XCTAssertEqual(FusionPolicy.predictedAngle(raw: 2, velocity: -1000, latency: 1), 0)
        XCTAssertEqual(FusionPolicy.predictedAngle(raw: 80, velocity: .nan, latency: 0.1), 80)
    }

    func testProjectionRemainsFiniteAndHingeFixed() {
        let size = CGSize(width: 620, height: 388)
        for start in [30.0, 90, 125, 130] { for angle in stride(from: 0.0, through: 135, by: 5) {
            let corners = DepthGeometry().corners(startAngle: start, currentAngle: angle, viewingDistanceRatio: 1, recession: 3, screenSize: size)
            XCTAssertTrue(corners.allSatisfy { $0.x.isFinite && $0.y.isFinite })
            XCTAssertEqual(corners[0].x, 0, accuracy: 0.001)
            XCTAssertEqual(corners[0].y, 0, accuracy: 0.001)
            XCTAssertEqual(corners[1].x, 620, accuracy: 0.001)
        } }
    }

    @MainActor
    func testRealMetalOutputChangesWithAngle() async throws {
        let result = try FusionRenderCheck.run(outputDirectory: nil)
        XCTAssertGreaterThan(result.openBrightness, result.closedBrightness * 1.2)
        XCTAssertGreaterThan(result.differentBytes, 1000)
    }
}
