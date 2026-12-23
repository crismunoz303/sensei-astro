import Foundation
public struct FrameQuality: Sendable, Equatable {
    public let laplacianVariance: Double
    public let clippedFraction: Double
    public let sampledPixelCount: Int
}
public enum FrameQualityAnalyzer {
    /// Sharpness proxy only. Noise and compression can inflate this metric.
    public static func measure(_ image: GrayImage) -> FrameQuality {
        var laplacian: [Double] = []
        laplacian.reserveCapacity((image.width - 2) * (image.height - 2))
        let clipped = image.pixels.reduce(into: 0) { count, value in if value <= 0.002 || value >= 0.998 { count += 1 } }
        for y in 1..<(image.height - 1) {
            for x in 1..<(image.width - 1) {
                laplacian.append(image[x - 1, y] + image[x + 1, y] + image[x, y - 1] + image[x, y + 1] - 4 * image[x, y])
            }
        }
        let mean = laplacian.reduce(0, +) / Double(max(1, laplacian.count))
        let variance = laplacian.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(max(1, laplacian.count))
        return FrameQuality(laplacianVariance: variance, clippedFraction: Double(clipped) / Double(image.pixels.count), sampledPixelCount: laplacian.count)
    }
}
public struct StackFrame: Sendable {
    public let image: GrayImage
    public let shiftX: Double
    public let shiftY: Double
    public let weight: Double
    public init(image: GrayImage, shiftX: Double, shiftY: Double, weight: Double = 1) {
        self.image = image; self.shiftX = shiftX; self.shiftY = shiftY; self.weight = max(0, weight)
    }
}
public struct StackResult: Sendable, Equatable {
    public let image: GrayImage
    public let contributingFrameCount: Int
    public let coveredPixelFraction: Double
}
public enum StackIntegrator {
    /// Weighted mean for frames already registered to a common reference.
    /// Local rejection and adaptive patch integration are later stages.
    public static func weightedMean(_ frames: [StackFrame]) throws -> StackResult {
        guard let first = frames.first else { throw AstroLabCoreError.noUsableFrames }
        let width = first.image.width, height = first.image.height
        guard frames.allSatisfy({ $0.image.width == width && $0.image.height == height }) else { throw AstroLabCoreError.mismatchedDimensions }
        var sums = Array(repeating: 0.0, count: width * height), weights = Array(repeating: 0.0, count: width * height)
        var used = 0
        for frame in frames where frame.weight > 0 {
            used += 1
            for y in 0..<height {
                for x in 0..<width {
                    guard let value = bilinear(frame.image, x: Double(x) + frame.shiftX, y: Double(y) + frame.shiftY) else { continue }
                    let i = y * width + x
                    sums[i] += value * frame.weight; weights[i] += frame.weight
                }
            }
        }
        guard used > 0 else { throw AstroLabCoreError.noUsableFrames }
        var covered = 0
        for i in sums.indices { if weights[i] > 0 { sums[i] /= weights[i]; covered += 1 } }
        return StackResult(image: try GrayImage(width: width, height: height, pixels: sums), contributingFrameCount: used, coveredPixelFraction: Double(covered) / Double(sums.count))
    }
    private static func bilinear(_ image: GrayImage, x: Double, y: Double) -> Double? {
        guard x >= 0, y >= 0, x < Double(image.width - 1), y < Double(image.height - 1) else { return nil }
        let x0 = Int(floor(x)), y0 = Int(floor(y)), fx = x - Double(x0), fy = y - Double(y0)
        let top = image[x0, y0] * (1 - fx) + image[x0 + 1, y0] * fx
        let bottom = image[x0, y0 + 1] * (1 - fx) + image[x0 + 1, y0 + 1] * fx
        return top * (1 - fy) + bottom * fy
    }
}
