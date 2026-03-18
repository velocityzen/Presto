import Firmware

public struct EmptyView: View, StackContent {
    public init() {}

    public func measure(in proposedSize: Size) -> Size {
        Size(width: 0, height: 0)
    }

    public func render(in rect: Rect, on frameBuffer: FrameBuffer) {}

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        nil
    }
}

public struct TupleView2<First: StackContent, Second: StackContent>: StackContent {
    public let first: First
    public let second: Second

    public init(first: First, second: Second) {
        self.first = first
        self.second = second
    }

    public func stackMeasure(axis: StackAxis, in proposedSize: Size, spacing: Int) -> Size {
        let firstSize = first.stackMeasure(axis: axis, in: proposedSize, spacing: spacing)
        let secondSize = second.stackMeasure(axis: axis, in: proposedSize, spacing: spacing)
        let spacingValue = stackSpacing(
            axis: axis,
            firstSize: firstSize,
            secondSize: secondSize,
            spacing: spacing
        )

        switch axis {
        case .horizontal:
            return Size(
                width: firstSize.width + spacingValue + secondSize.width,
                height: max(firstSize.height, secondSize.height)
            )
        case .vertical:
            return Size(
                width: max(firstSize.width, secondSize.width),
                height: firstSize.height + spacingValue + secondSize.height
            )
        }
    }

    public func stackRender(
        axis: StackAxis,
        alignment: StackAlignment,
        in rect: Rect,
        on frameBuffer: FrameBuffer,
        spacing: Int
    ) {
        let firstSize = first.stackMeasure(axis: axis, in: rect.size, spacing: spacing)
        let secondSize = second.stackMeasure(axis: axis, in: rect.size, spacing: spacing)
        let spacingValue = stackSpacing(
            axis: axis,
            firstSize: firstSize,
            secondSize: secondSize,
            spacing: spacing
        )

        let firstRect = childRect(
            axis: axis,
            alignment: alignment,
            containerRect: rect,
            childSize: firstSize,
            mainAxisOffset: 0
        )
        let secondRect = childRect(
            axis: axis,
            alignment: alignment,
            containerRect: rect,
            childSize: secondSize,
            mainAxisOffset: mainAxisExtent(for: firstSize, axis: axis) + spacingValue
        )

        first.stackRender(
            axis: axis,
            alignment: alignment,
            in: firstRect,
            on: frameBuffer,
            spacing: spacing
        )
        second.stackRender(
            axis: axis,
            alignment: alignment,
            in: secondRect,
            on: frameBuffer,
            spacing: spacing
        )
    }

    public func stackAction(
        at point: Point,
        axis: StackAxis,
        alignment: StackAlignment,
        in rect: Rect,
        spacing: Int
    ) -> ViewAction? {
        let firstSize = first.stackMeasure(axis: axis, in: rect.size, spacing: spacing)
        let secondSize = second.stackMeasure(axis: axis, in: rect.size, spacing: spacing)
        let spacingValue = stackSpacing(
            axis: axis,
            firstSize: firstSize,
            secondSize: secondSize,
            spacing: spacing
        )

        let firstRect = childRect(
            axis: axis,
            alignment: alignment,
            containerRect: rect,
            childSize: firstSize,
            mainAxisOffset: 0
        )
        if let action = first.stackAction(
            at: point,
            axis: axis,
            alignment: alignment,
            in: firstRect,
            spacing: spacing
        ) {
            return action
        }

        let secondRect = childRect(
            axis: axis,
            alignment: alignment,
            containerRect: rect,
            childSize: secondSize,
            mainAxisOffset: mainAxisExtent(for: firstSize, axis: axis) + spacingValue
        )
        return second.stackAction(
            at: point,
            axis: axis,
            alignment: alignment,
            in: secondRect,
            spacing: spacing
        )
    }
}

@resultBuilder
public enum ViewBuilder {
    public static func buildBlock() -> EmptyView {
        EmptyView()
    }

    public static func buildBlock<Content: StackContent>(_ content: Content) -> Content {
        content
    }

    public static func buildBlock<First: StackContent, Second: StackContent>(
        _ first: First,
        _ second: Second
    ) -> TupleView2<First, Second> {
        TupleView2(first: first, second: second)
    }

    public static func buildBlock<First: StackContent, Second: StackContent, Third: StackContent>(
        _ first: First,
        _ second: Second,
        _ third: Third
    ) -> TupleView2<First, TupleView2<Second, Third>> {
        TupleView2(first: first, second: TupleView2(first: second, second: third))
    }

    public static func buildBlock<
        First: StackContent, Second: StackContent, Third: StackContent, Fourth: StackContent
    >(
        _ first: First,
        _ second: Second,
        _ third: Third,
        _ fourth: Fourth
    ) -> TupleView2<First, TupleView2<Second, TupleView2<Third, Fourth>>> {
        TupleView2(
            first: first,
            second: TupleView2(
                first: second,
                second: TupleView2(first: third, second: fourth)
            )
        )
    }

    public static func buildBlock<
        First: StackContent,
        Second: StackContent,
        Third: StackContent,
        Fourth: StackContent,
        Fifth: StackContent
    >(
        _ first: First,
        _ second: Second,
        _ third: Third,
        _ fourth: Fourth,
        _ fifth: Fifth
    ) -> TupleView2<First, TupleView2<Second, TupleView2<Third, TupleView2<Fourth, Fifth>>>> {
        TupleView2(
            first: first,
            second: TupleView2(
                first: second,
                second: TupleView2(
                    first: third,
                    second: TupleView2(first: fourth, second: fifth)
                )
            )
        )
    }

    public static func buildBlock<
        First: StackContent,
        Second: StackContent,
        Third: StackContent,
        Fourth: StackContent,
        Fifth: StackContent,
        Sixth: StackContent
    >(
        _ first: First,
        _ second: Second,
        _ third: Third,
        _ fourth: Fourth,
        _ fifth: Fifth,
        _ sixth: Sixth
    ) -> TupleView2<
        First, TupleView2<Second, TupleView2<Third, TupleView2<Fourth, TupleView2<Fifth, Sixth>>>>
    > {
        TupleView2(
            first: first,
            second: TupleView2(
                first: second,
                second: TupleView2(
                    first: third,
                    second: TupleView2(
                        first: fourth,
                        second: TupleView2(first: fifth, second: sixth)
                    )
                )
            )
        )
    }

    public static func buildBlock<
        First: StackContent,
        Second: StackContent,
        Third: StackContent,
        Fourth: StackContent,
        Fifth: StackContent,
        Sixth: StackContent,
        Seventh: StackContent
    >(
        _ first: First,
        _ second: Second,
        _ third: Third,
        _ fourth: Fourth,
        _ fifth: Fifth,
        _ sixth: Sixth,
        _ seventh: Seventh
    ) -> TupleView2<
        First,
        TupleView2<
            Second,
            TupleView2<Third, TupleView2<Fourth, TupleView2<Fifth, TupleView2<Sixth, Seventh>>>>
        >
    > {
        TupleView2(
            first: first,
            second: TupleView2(
                first: second,
                second: TupleView2(
                    first: third,
                    second: TupleView2(
                        first: fourth,
                        second: TupleView2(
                            first: fifth,
                            second: TupleView2(first: sixth, second: seventh)
                        )
                    )
                )
            )
        )
    }

    public static func buildOptional<Content: StackContent>(
        _ content: Content?
    ) -> AnyStackContent {
        if let content {
            return AnyStackContent(content)
        }

        return AnyStackContent(EmptyView())
    }

    public static func buildEither<Content: StackContent>(
        first content: Content
    ) -> AnyStackContent {
        AnyStackContent(content)
    }

    public static func buildEither<Content: StackContent>(
        second content: Content
    ) -> AnyStackContent {
        AnyStackContent(content)
    }
}
