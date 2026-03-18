import Firmware

public struct HStack<Content: StackContent>: View, StackContent {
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
        content.stackMeasure(axis: .horizontal, in: proposedSize, spacing: spacing)
    }

    public func render(in rect: Rect, on frameBuffer: FrameBuffer) {
        let contentSize = content.stackMeasure(axis: .horizontal, in: rect.size, spacing: spacing)
        let contentRect = childRect(
            axis: .horizontal,
            alignment: alignment,
            containerRect: rect,
            childSize: contentSize,
            mainAxisOffset: 0
        )

        content.stackRender(
            axis: .horizontal,
            alignment: alignment,
            in: contentRect,
            on: frameBuffer,
            spacing: spacing
        )
    }

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        let contentSize = content.stackMeasure(axis: .horizontal, in: rect.size, spacing: spacing)
        let contentRect = childRect(
            axis: .horizontal,
            alignment: alignment,
            containerRect: rect,
            childSize: contentSize,
            mainAxisOffset: 0
        )

        return content.stackAction(
            at: point,
            axis: .horizontal,
            alignment: alignment,
            in: contentRect,
            spacing: spacing
        )
    }
}
