import Foundation
import Testing
@testable import GlossaCapture

/// Assignment 3: Unit tests for ChangeDetector.changedFraction().
@Suite("ChangeDetector.changedFraction")
struct ChangeDetectorAssignmentTests {

    // MARK: - Standard Pixel Comparisons

    @Test("Identical pixel arrays return zero change")
    func identicalPixels() {
        let previous: [UInt32] = [10, 20, 30, 40]
        let current: [UInt32] = [10, 20, 30, 40]

        let fraction = ChangeDetector.changedFraction(
            previous, current
        )

        #expect(fraction == 0.0)
    }

    @Test("Completely different pixels return full change")
    func completelyDifferentPixels() {
        let previous: [UInt32] = [10, 20, 30, 40]
        let current: [UInt32] = [50, 60, 70, 80]

        let fraction = ChangeDetector.changedFraction(
            previous, current
        )

        #expect(fraction == 1.0)
    }

    @Test("Partially changed pixels return the correct fraction")
    func partiallyChangedPixels() {
        let previous: [UInt32] = [10, 20, 30, 40]
        let current: [UInt32] = [10, 20, 30, 50]

        let fraction = ChangeDetector.changedFraction(
            previous, current
        )

        #expect(fraction == 0.25)
    }

    // MARK: - Empty and Unequal Arrays

    @Test("Unequal array lengths return full change")
    func unequalArrayLengths() {
        let previous: [UInt32] = [10, 20, 30]
        let current: [UInt32] = [10, 20, 30, 40]

        let fraction = ChangeDetector.changedFraction(
            previous, current
        )

        #expect(fraction == 1.0)
    }

    @Test("Two empty arrays return zero change")
    func emptyArrays() {
        let previous: [UInt32] = []
        let current: [UInt32] = []

        let fraction = ChangeDetector.changedFraction(
            previous, current
        )

        #expect(fraction == 0.0)
    }

    @Test("Comparing an empty array with a nonempty array returns full change")
    func oneEmptyArray() {
        let empty: [UInt32] = []
        let nonempty: [UInt32] = [10, 20, 30]

        let forward = ChangeDetector.changedFraction(
            empty, nonempty
        )

        let reverse = ChangeDetector.changedFraction(
            nonempty, empty
        )

        #expect(forward == 1.0)
        #expect(reverse == 1.0)
    }

    // MARK: - Boundary Conditions

    @Test(
        "Single-pixel comparisons return the correct fraction",
        arguments: [true, false]
    )
    func singlePixelComparison(identical: Bool) {
        let previous: [UInt32] = [10]
        let current: [UInt32] = [identical ? 10 : 20]

        let fraction = ChangeDetector.changedFraction(
            previous, current
        )

        let expected = identical ? 0.0 : 1.0

        #expect(fraction == expected)
    }

    @Test(
        "Pixel fractions near the detection threshold are accurate",
        arguments: [1, 2, 3]
    )
    func thresholdFractions(changedPixels: Int) {
        let previous = Array(
            repeating: UInt32(0), count: 100
        )

        var current = previous

        for index in 0..<changedPixels {
            current[index] = 1
        }

        let fraction = ChangeDetector.changedFraction(
            previous, current
        )

        let expected = Double(changedPixels) / 100.0

        #expect(fraction == expected)
    }

    // MARK: - Pixel Positions

    @Test("Pixels in different positions are counted as changed")
    func differentPixelPositions() {
        let previous: [UInt32] = [10, 20, 30, 40]
        let current: [UInt32] = [40, 30, 20, 10]

        let fraction = ChangeDetector.changedFraction(
            previous, current
        )

        #expect(fraction == 1.0)
    }

    // MARK: - Large Input

    @Test("Large pixel arrays return an accurate change fraction")
    func largePixelArrays() {
        let previous = Array(
            repeating: UInt32(0), count: 10000
        )

        var current = previous

        for index in 0..<2500 {
            current[index] = 1
        }

        let fraction = ChangeDetector.changedFraction(
            previous, current
        )

        #expect(fraction == 0.25)
    }
}