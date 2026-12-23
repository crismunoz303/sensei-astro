import XCTest
@testable import ORCAAstroLabCore
final class RegistrationTests: XCTestCase {
    func testRecoversKnownIntegerTranslation() throws {
        let reference = try makePattern(width: 48, height: 48)
        let moving = try shifted(reference, dx: 4, dy: -3)
        let result = try TranslationRegistrar.estimate(reference: reference, moving: moving, maximumShift: 8)
        XCTAssertEqual(result.shiftX, -4, accuracy: 0.15)
        XCTAssertEqual(result.shiftY, 3, accuracy: 0.15)
        XCTAssertGreaterThan(result.correlation, 0.95)
    }
    func testRejectsFlatImages() throws {
        let flat = try GrayImage(width: 16, height: 16, pixels: Array(repeating: 0.5, count: 256))
        XCTAssertThrowsError(try TranslationRegistrar.estimate(reference: flat, moving: flat))
    }
    private func makePattern(width: Int, height: Int) throws -> GrayImage {
        var values = Array(repeating: 0.0, count: width * height)
        for y in 0..<height {
            for x in 0..<width {
                let a = sin(Double(x) * 0.37) * cos(Double(y) * 0.23)
                let b = sin(Double(x + y) * 0.11)
                let crater = exp(-((Double(x - 17) * Double(x - 17) + Double(y - 29) * Double(y - 29)) / 80))
                values[y * width + x] = 0.5 + 0.2 * a + 0.1 * b + 0.15 * crater
            }
        }
        return try GrayImage(width: width, height: height, pixels: values)
    }
    private func shifted(_ source: GrayImage, dx: Int, dy: Int) throws -> GrayImage {
        var values = Array(repeating: 0.0, count: source.width * source.height)
        for y in 0..<source.height {
            for x in 0..<source.width {
                let sx = x - dx, sy = y - dy
                if sx >= 0 && sy >= 0 && sx < source.width && sy < source.height { values[y * source.width + x] = source[sx, sy] }
            }
        }
        return try GrayImage(width: source.width, height: source.height, pixels: values)
    }
}
