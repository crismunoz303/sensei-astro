import XCTest
@testable import ORCAAstroLabCore
final class StackingTests: XCTestCase {
    func testWeightedMeanPreservesIdenticalRegisteredInputs() throws {
        let values = (0..<100).map { Double($0) / 100.0 }
        let image = try GrayImage(width: 10, height: 10, pixels: values)
        let result = try StackIntegrator.weightedMean([
            StackFrame(image: image, shiftX: 0, shiftY: 0, weight: 1),
            StackFrame(image: image, shiftX: 0, shiftY: 0, weight: 2)
        ])
        XCTAssertEqual(result.contributingFrameCount, 2)
        XCTAssertEqual(result.image[4, 4], image[4, 4], accuracy: 1e-10)
        XCTAssertGreaterThan(result.coveredPixelFraction, 0.8)
    }
    func testQualityAnalyzerReturnsFiniteMetrics() throws {
        let pixels = (0..<400).map { index in 0.5 + 0.2 * sin(Double(index % 20) * 0.7) * cos(Double(index / 20) * 0.5) }
        let image = try GrayImage(width: 20, height: 20, pixels: pixels)
        let metrics = FrameQualityAnalyzer.measure(image)
        XCTAssertTrue(metrics.laplacianVariance.isFinite)
        XCTAssertGreaterThan(metrics.sampledPixelCount, 0)
        XCTAssertGreaterThanOrEqual(metrics.clippedFraction, 0)
    }
}
