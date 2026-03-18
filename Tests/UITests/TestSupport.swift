import Firmware
import PrestoUI
import Testing

struct ProbeView: View, StackContent {
    let size: Size
    let actionID: ViewAction

    init(width: Int, height: Int, actionID: ViewAction = 1) {
        self.size = Size(width: width, height: height)
        self.actionID = actionID
    }

    func measure(in proposedSize: Size) -> Size {
        size
    }

    func render(in rect: Rect, on frameBuffer: FrameBuffer) {}

    func action(at point: Point, in rect: Rect) -> ViewAction? {
        guard point.x >= rect.origin.x, point.x < rect.origin.x + rect.size.width else {
            return nil
        }

        guard point.y >= rect.origin.y, point.y < rect.origin.y + rect.size.height else {
            return nil
        }

        return actionID
    }
}

func expectNoAction<V: View>(_ view: V, at point: Point, in rect: Rect) {
    #expect(view.action(at: point, in: rect) == nil)
}
