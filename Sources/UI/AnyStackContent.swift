import Firmware

public struct AnyStackContent: StackContent {
    private let measureBody: (StackAxis, Size, Int) -> Size
    private let renderBody: (StackAxis, StackAlignment, Rect, FrameBuffer, Int) -> Void
    private let actionBody: (Point, StackAxis, StackAlignment, Rect, Int) -> ViewAction?

    public init<Content: StackContent>(_ content: Content) {
        self.measureBody = { axis, proposedSize, spacing in
            content.stackMeasure(axis: axis, in: proposedSize, spacing: spacing)
        }
        self.renderBody = { axis, alignment, rect, frameBuffer, spacing in
            content.stackRender(
                axis: axis,
                alignment: alignment,
                in: rect,
                on: frameBuffer,
                spacing: spacing
            )
        }
        self.actionBody = { point, axis, alignment, rect, spacing in
            content.stackAction(
                at: point,
                axis: axis,
                alignment: alignment,
                in: rect,
                spacing: spacing
            )
        }
    }

    public func stackMeasure(axis: StackAxis, in proposedSize: Size, spacing: Int) -> Size {
        measureBody(axis, proposedSize, spacing)
    }

    public func stackRender(
        axis: StackAxis,
        alignment: StackAlignment,
        in rect: Rect,
        on frameBuffer: FrameBuffer,
        spacing: Int
    ) {
        renderBody(axis, alignment, rect, frameBuffer, spacing)
    }

    public func stackAction(
        at point: Point,
        axis: StackAxis,
        alignment: StackAlignment,
        in rect: Rect,
        spacing: Int
    ) -> ViewAction? {
        actionBody(point, axis, alignment, rect, spacing)
    }
}
