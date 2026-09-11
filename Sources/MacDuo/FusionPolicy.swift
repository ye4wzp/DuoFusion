import Foundation

/// Independently implemented policies for calibration, cancellation and lid prediction.
enum FusionPolicy {
    static func calibratedStart(angle: Double) -> Double? {
        guard angle.isFinite, (30...135).contains(angle) else { return nil }
        // Leave a comfortable margin so a resting screen never flickers at its endpoint.
        return min(130, angle - 4)
    }

    static func canCapture(running: Bool, enabled: Bool, preview: Bool, suspended: Bool, permission: Bool) -> Bool {
        running && (enabled || preview) && !suspended && permission
    }

    static func predictedAngle(raw: Double, velocity: Double, latency: Double) -> Double {
        guard raw.isFinite else { return 0 }
        guard velocity.isFinite, latency.isFinite, velocity < 0 else { return raw }
        return max(0, raw - min(4, max(0, -velocity * latency)))
    }
}
