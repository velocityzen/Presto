import Firmware

public struct Spacer: View, StackContent {
    public let width: Int
    public let height: Int

    public init(width: Int = 0, height: Int = 0) {
        self.width = max(0, width)
        self.height = max(0, height)
    }

    public func measure(in proposedSize: Size) -> Size {
        Size(width: width, height: height)
    }

    public func render(in rect: Rect, on frameBuffer: FrameBuffer) {}

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        nil
    }
}
