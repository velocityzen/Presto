import Firmware
import PrestoUI
import Testing

@Suite("View Builder")
struct ViewBuilderTests {
    @Test
    func ifElseTrueBranchParticipatesInLayout() {
        let includePrimary = true
        let view = VStack(alignment: .leading, spacing: 0) {
            if includePrimary {
                ProbeView(width: 20, height: 10, actionID: 101)
            } else {
                ProbeView(width: 40, height: 10, actionID: 102)
            }
        }
        let rect = Rect(x: 0, y: 0, width: 100, height: 30)

        #expect(view.measure(in: rect.size) == Size(width: 20, height: 10))
        #expect(view.action(at: Point(x: 10, y: 5), in: rect) == 101)
        expectNoAction(view, at: Point(x: 30, y: 5), in: rect)
    }

    @Test
    func ifElseFalseBranchParticipatesInLayout() {
        let includePrimary = false
        let view = VStack(alignment: .leading, spacing: 0) {
            if includePrimary {
                ProbeView(width: 20, height: 10, actionID: 101)
            } else {
                ProbeView(width: 40, height: 10, actionID: 102)
            }
        }
        let rect = Rect(x: 0, y: 0, width: 100, height: 30)

        #expect(view.measure(in: rect.size) == Size(width: 40, height: 10))
        #expect(view.action(at: Point(x: 30, y: 5), in: rect) == 102)
        expectNoAction(view, at: Point(x: 45, y: 5), in: rect)
    }

    @Test
    func nestedConditionalsStillRespectStackSpacing() {
        let showButton = true
        let view = VStack(alignment: .leading, spacing: 8) {
            ProbeView(width: 30, height: 10, actionID: 121)
            if showButton {
                ProbeView(width: 40, height: 12, actionID: 122)
            } else {
                Spacer(height: 12)
            }
            ProbeView(width: 50, height: 14, actionID: 123)
        }
        let rect = Rect(x: 0, y: 0, width: 100, height: 80)

        #expect(view.measure(in: rect.size) == Size(width: 50, height: 52))
        #expect(view.action(at: Point(x: 5, y: 5), in: rect) == 121)
        #expect(view.action(at: Point(x: 5, y: 22), in: rect) == 122)
        #expect(view.action(at: Point(x: 5, y: 45), in: rect) == 123)
    }

    @Test
    func elseBranchCanPreserveReservedStackSpace() {
        let showButton = false
        let view = VStack(alignment: .leading, spacing: 8) {
            ProbeView(width: 30, height: 10, actionID: 131)
            if showButton {
                ProbeView(width: 40, height: 12, actionID: 132)
            } else {
                Spacer(height: 12)
            }
            ProbeView(width: 50, height: 14, actionID: 133)
        }

        #expect(view.measure(in: Size(width: 100, height: 100)) == Size(width: 50, height: 52))
    }
}
