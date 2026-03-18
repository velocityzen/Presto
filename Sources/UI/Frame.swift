import Firmware

public struct Frame<Content: View>: View, StackContent {
    public let content: Content
    public let width: Int?
    public let height: Int?
    public let expandsHorizontally: Bool
    public let expandsVertically: Bool
    public let alignment: ViewAlignment

    public init(
        content: Content,
        width: Int? = nil,
        height: Int? = nil,
        expandsHorizontally: Bool = false,
        expandsVertically: Bool = false,
        alignment: ViewAlignment = .center
    ) {
        self.content = content
        self.width = width.map { max(0, $0) }
        self.height = height.map { max(0, $0) }
        self.expandsHorizontally = expandsHorizontally
        self.expandsVertically = expandsVertically
        self.alignment = alignment
    }

    public func measure(in proposedSize: Size) -> Size {
        let childSize = content.measure(in: childProposedSize(from: proposedSize))

        return Size(
            width: resolvedExtent(
                fixedExtent: width,
                expands: expandsHorizontally,
                proposedExtent: proposedSize.width,
                childExtent: childSize.width
            ),
            height: resolvedExtent(
                fixedExtent: height,
                expands: expandsVertically,
                proposedExtent: proposedSize.height,
                childExtent: childSize.height
            )
        )
    }

    public func render(in rect: Rect, on frameBuffer: FrameBuffer) {
        let childSize = content.measure(in: childProposedSize(from: rect.size))
        let childRect = alignedRect(
            containerRect: rect,
            contentSize: Size(
                width: min(rect.size.width, childSize.width),
                height: min(rect.size.height, childSize.height)
            ),
            alignment: alignment
        )

        content.render(in: childRect, on: frameBuffer)
    }

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        let childSize = content.measure(in: childProposedSize(from: rect.size))
        let childRect = alignedRect(
            containerRect: rect,
            contentSize: Size(
                width: min(rect.size.width, childSize.width),
                height: min(rect.size.height, childSize.height)
            ),
            alignment: alignment
        )

        return content.action(at: point, in: childRect)
    }

    private func childProposedSize(from proposedSize: Size) -> Size {
        Size(
            width: width ?? proposedSize.width,
            height: height ?? proposedSize.height
        )
    }

    private func resolvedExtent(
        fixedExtent: Int?,
        expands: Bool,
        proposedExtent: Int,
        childExtent: Int
    ) -> Int {
        if let fixedExtent {
            return fixedExtent
        }

        if expands {
            return proposedExtent
        }

        return childExtent
    }
}

extension View {
    public func frame(
        width: Int? = nil,
        height: Int? = nil,
        maxWidth: Bool = false,
        maxHeight: Bool = false,
        alignment: ViewAlignment = .center
    ) -> Frame<Self> {
        Frame(
            content: self,
            width: width,
            height: height,
            expandsHorizontally: maxWidth,
            expandsVertically: maxHeight,
            alignment: alignment
        )
    }
}
