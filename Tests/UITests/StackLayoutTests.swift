import Firmware
import PrestoUI
import Testing

@Suite("Stack Layout")
struct StackLayoutTests {
    @Test
    func vStackMeasureAddsChildHeightsAndSpacing() {
        let view = VStack(alignment: .leading, spacing: 4) {
            ProbeView(width: 10, height: 5)
            ProbeView(width: 12, height: 7)
        }

        #expect(view.measure(in: Size(width: 100, height: 100)) == Size(width: 12, height: 16))
    }

    @Test
    func vStackSkipsSpacingWhenAChildHasNoHeight() {
        let view = VStack(alignment: .leading, spacing: 9) {
            ProbeView(width: 10, height: 0)
            ProbeView(width: 12, height: 7)
        }

        #expect(view.measure(in: Size(width: 100, height: 100)) == Size(width: 12, height: 7))
    }

    @Test
    func vStackCenterAlignmentCentersChildrenHorizontally() {
        let view = VStack(alignment: .center, spacing: 4) {
            ProbeView(width: 20, height: 10, actionID: 11)
            ProbeView(width: 10, height: 8, actionID: 12)
        }
        let rect = Rect(x: 0, y: 0, width: 100, height: 40)

        #expect(view.action(at: Point(x: 50, y: 5), in: rect) == 11)
        #expect(view.action(at: Point(x: 50, y: 16), in: rect) == 12)
        expectNoAction(view, at: Point(x: 10, y: 5), in: rect)
    }

    @Test
    func vStackTrailingAlignmentUsesRightEdge() {
        let view = VStack(alignment: .trailing, spacing: 0) {
            ProbeView(width: 20, height: 10, actionID: 21)
        }
        let rect = Rect(x: 0, y: 0, width: 100, height: 40)

        #expect(view.action(at: Point(x: 90, y: 5), in: rect) == 21)
        expectNoAction(view, at: Point(x: 79, y: 5), in: rect)
    }

    @Test
    func hStackMeasureAddsChildWidthsAndSpacing() {
        let view = HStack(alignment: .center, spacing: 3) {
            ProbeView(width: 10, height: 5)
            ProbeView(width: 12, height: 7)
        }

        #expect(view.measure(in: Size(width: 100, height: 100)) == Size(width: 25, height: 7))
    }

    @Test
    func hStackSkipsSpacingWhenAChildHasNoWidth() {
        let view = HStack(alignment: .center, spacing: 9) {
            ProbeView(width: 0, height: 5)
            ProbeView(width: 12, height: 7)
        }

        #expect(view.measure(in: Size(width: 100, height: 100)) == Size(width: 12, height: 7))
    }

    @Test
    func hStackCenterAlignmentCentersChildrenVertically() {
        let view = HStack(alignment: .center, spacing: 4) {
            ProbeView(width: 20, height: 10, actionID: 31)
            ProbeView(width: 10, height: 8, actionID: 32)
        }
        let rect = Rect(x: 0, y: 0, width: 60, height: 40)

        #expect(view.action(at: Point(x: 5, y: 20), in: rect) == 31)
        #expect(view.action(at: Point(x: 26, y: 20), in: rect) == 32)
        expectNoAction(view, at: Point(x: 5, y: 5), in: rect)
    }

    @Test
    func hStackTrailingAlignmentPlacesChildrenAtBottom() {
        let view = HStack(alignment: .trailing, spacing: 0) {
            ProbeView(width: 20, height: 10, actionID: 41)
        }
        let rect = Rect(x: 0, y: 0, width: 100, height: 40)

        #expect(view.action(at: Point(x: 5, y: 35), in: rect) == 41)
        expectNoAction(view, at: Point(x: 5, y: 29), in: rect)
    }
}
