import Foundation
public enum AstroLabCoreError: Error, Equatable {
    case invalidDimensions, mismatchedDimensions, insufficientTexture, noUsableFrames
}
/// Single-channel normalized image data used by the deterministic processing core.
public struct GrayImage: Sendable, Equatable {
    public let width: Int
    public let height: Int
    public let pixels: [Double]
    public init(width: Int, height: Int, pixels: [Double]) throws {
        guard width > 2, height > 2, pixels.count == width * height else { throw AstroLabCoreError.invalidDimensions }
        self.width = width; self.height = height; self.pixels = pixels
    }
    public subscript(x: Int, y: Int) -> Double { pixels[y * width + x] }
}
public struct RegistrationResult: Sendable, Equatable {
    /// Offset to sample from the moving image to align it to the reference.
    public let shiftX: Double
    public let shiftY: Double
    /// A high correlation score is not, by itself, proof of a correct match.
    public let correlation: Double
    public let overlapFraction: Double
}
public enum TranslationRegistrar {
    /// Global translation prototype using normalized cross-correlation and
    /// parabolic subpixel refinement. Not a production local lunar registrar.
    public static func estimate(reference: GrayImage, moving: GrayImage, maximumShift: Int = 12) throws -> RegistrationResult {
        guard reference.width == moving.width, reference.height == moving.height else { throw AstroLabCoreError.mismatchedDimensions }
        let radius = max(1, min(maximumShift, min(reference.width, reference.height) / 3))
        let step = max(1, min(reference.width, reference.height) / 192)
        func correlation(dx: Int, dy: Int) -> Double? {
            let x0 = max(1, -dx + 1), y0 = max(1, -dy + 1)
            let x1 = min(reference.width - 1, reference.width - dx - 1)
            let y1 = min(reference.height - 1, reference.height - dy - 1)
            guard x1 > x0, y1 > y0 else { return nil }
            var sumA = 0.0, sumB = 0.0, sumAA = 0.0, sumBB = 0.0, sumAB = 0.0, count = 0.0
            var y = y0
            while y < y1 {
                var x = x0
                while x < x1 {
                    let a = reference[x, y], b = moving[x + dx, y + dy]
                    sumA += a; sumB += b; sumAA += a * a; sumBB += b * b; sumAB += a * b
                    count += 1; x += step
                }
                y += step
            }
            guard count > 16 else { return nil }
            let va = sumAA - sumA * sumA / count, vb = sumBB - sumB * sumB / count
            guard va > 1e-10, vb > 1e-10 else { return nil }
            return (sumAB - sumA * sumB / count) / sqrt(va * vb)
        }
        var bestX = 0, bestY = 0, bestScore = -Double.infinity
        for dy in -radius...radius {
            for dx in -radius...radius {
                if let score = correlation(dx: dx, dy: dy), score > bestScore { bestScore = score; bestX = dx; bestY = dy }
            }
        }
        guard bestScore.isFinite else { throw AstroLabCoreError.insufficientTexture }
        func offset(_ left: Double?, _ center: Double, _ right: Double?) -> Double {
            guard let left, let right else { return 0 }
            let denominator = left - 2 * center + right
            guard denominator < -1e-12 else { return 0 }
            return max(-0.5, min(0.5, 0.5 * (left - right) / denominator))
        }
        let subX = offset(correlation(dx: bestX - 1, dy: bestY), bestScore, correlation(dx: bestX + 1, dy: bestY))
        let subY = offset(correlation(dx: bestX, dy: bestY - 1), bestScore, correlation(dx: bestX, dy: bestY + 1))
        let overlap = Double((reference.width - abs(bestX)) * (reference.height - abs(bestY))) / Double(reference.width * reference.height)
        return RegistrationResult(shiftX: Double(bestX) + subX, shiftY: Double(bestY) + subY, correlation: bestScore, overlapFraction: overlap)
    }
}
