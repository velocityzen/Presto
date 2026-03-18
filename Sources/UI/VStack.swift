import Firmware

public struct VStack<Content: StackContent>: View, StackContent {
    private let alignment: StackAlignment
    private let spacing: Int
    private let content: Content

    public init(
        alignment: StackAlignment = .center,
        spacing: Int = 0,
        @ViewBuilder content: () -> Content
    ) {
        self.alignment = alignment
        self.spacing = max(0, spacing)
        self.content = content()
    }

    public func measure(in proposedSize: Size) -> Size {
        content.stackMeasure(axis: .vertical, in: proposedSize, spacing: spacing)
    }

    public func render(in rect: Rect, on frameBuffer: FrameBuffer) {
        content.stackRender(
            axis: .vertical,
            alignment: alignment,
            in: rect,
            on: frameBuffer,
            spacing: spacing
        )
    }

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        content.stackAction(
            at: point,
            axis: .vertical,
            alignment: alignment,
            in: rect,
            spacing: spacing
        )
    }
}
