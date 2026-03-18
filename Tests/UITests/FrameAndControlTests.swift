import Firmware
import PrestoUI
import Testing

@Suite("Frame And Control")
struct FrameAndControlTests {
    @Test
    func frameMeasureUsesFixedDimensions() {
        let view = ProbeView(width: 20, height: 10)
            .frame(width: 80, height: 30)

        #expect(view.measure(in: Size(width: 200, height: 200)) == Size(width: 80, height: 30))
    }

    @Test
    func frameMeasureUsesExpandedWidthAndChildHeight() {
        let view = ProbeView(width: 20, height: 10)
            .frame(maxWidth: true, alignment: .leading)

        #expect(view.measure(in: Size(width: 120, height: 50)) == Size(width: 120, height: 10))
    }

    @Test
    func frameActionRespectsLeadingAlignment() {
        let view = ProbeView(width: 20, height: 10, actionID: 51)
            .frame(width: 100, height: 40, alignment: .leading)
        let rect = Rect(x: 0, y: 0, width: 100, height: 40)

        #expect(view.action(at: Point(x: 10, y: 20), in: rect) == 51)
        expectNoAction(view, at: Point(x: 40, y: 20), in: rect)
    }

    @Test
    func frameActionRespectsBottomTrailingAlignment() {
        let view = ProbeView(width: 20, height: 10, actionID: 52)
            .frame(width: 100, height: 40, alignment: .bottomTrailing)
        let rect = Rect(x: 0, y: 0, width: 100, height: 40)

        #expect(view.action(at: Point(x: 90, y: 35), in: rect) == 52)
        expectNoAction(view, at: Point(x: 79, y: 29), in: rect)
    }

    @Test
    func textMeasureRespectsScale() {
        let view = Text("TEST").scale(2)

        #expect(view.measure(in: Size(width: 100, height: 100)) == Size(width: 48, height: 14))
    }

    @Test
    func badgeMeasureIncludesPaddingAndMinimums() {
        let view = Badge(
            "OK",
            style: BadgeStyle(
                minimumWidth: 40, minimumHeight: 20, horizontalPadding: 5, verticalPadding: 3)
        )

        #expect(view.measure(in: Size(width: 100, height: 100)) == Size(width: 40, height: 20))
    }

    @Test
    func buttonMeasureUsesTitlePadding() {
        let view = Button<EmptyView>("OK", action: 77)

        #expect(view.measure(in: Size(width: 100, height: 100)) == Size(width: 32, height: 27))
    }

    @Test
    func buttonMeasureHonorsMinimumSize() {
        let view = Button<EmptyView>(
            "OK",
            action: 77,
            style: ButtonStyle(minimumWidth: 60, minimumHeight: 30)
        )

        #expect(view.measure(in: Size(width: 100, height: 100)) == Size(width: 60, height: 30))
    }

    @Test
    func buttonActionOnlyTriggersInsideBounds() {
        let view = Button<EmptyView>("OK", action: 88)
        let rect = Rect(x: 10, y: 20, width: 32, height: 27)

        #expect(view.action(at: Point(x: 20, y: 30), in: rect) == 88)
        expectNoAction(view, at: Point(x: 9, y: 30), in: rect)
    }

    @Test
    func disabledButtonSuppressesAction() {
        let view = Button<EmptyView>("OK", action: 88).disabled(true)
        let rect = Rect(x: 10, y: 20, width: 32, height: 27)

        expectNoAction(view, at: Point(x: 20, y: 30), in: rect)
    }

    @Test
    func imageMeasureUsesPixelDimensionsAndScale() {
        let image = Image(
            ImageData(
                width: 3, height: 2, colors: [.white, .black, .white, .black, .white, .black]),
            scale: 4
        )

        #expect(image.measure(in: Size(width: 100, height: 100)) == Size(width: 12, height: 8))
    }
}
