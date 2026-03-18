import Firmware

public typealias ViewAction = UInt16

public enum StackAlignment: Sendable {
    case leading
    case center
    case trailing
}

public enum StackAxis: Sendable {
    case horizontal
    case vertical
}

public enum HorizontalAlignment: Sendable {
    case leading
    case center
    case trailing
}

public enum VerticalAlignment: Sendable {
    case top
    case center
    case bottom
}

public struct ViewAlignment: Sendable {
    public let horizontal: HorizontalAlignment
    public let vertical: VerticalAlignment

    public init(
        horizontal: HorizontalAlignment = .center,
        vertical: VerticalAlignment = .center
    ) {
        self.horizontal = horizontal
        self.vertical = vertical
    }

    public static let topLeading = ViewAlignment(horizontal: .leading, vertical: .top)
    public static let top = ViewAlignment(horizontal: .center, vertical: .top)
    public static let topTrailing = ViewAlignment(horizontal: .trailing, vertical: .top)
    public static let leading = ViewAlignment(horizontal: .leading, vertical: .center)
    public static let center = ViewAlignment(horizontal: .center, vertical: .center)
    public static let trailing = ViewAlignment(horizontal: .trailing, vertical: .center)
    public static let bottomLeading = ViewAlignment(horizontal: .leading, vertical: .bottom)
    public static let bottom = ViewAlignment(horizontal: .center, vertical: .bottom)
    public static let bottomTrailing = ViewAlignment(horizontal: .trailing, vertical: .bottom)
}

public protocol View {
    func measure(in proposedSize: Size) -> Size
    func render(in rect: Rect, on frameBuffer: FrameBuffer)
    func action(at point: Point, in rect: Rect) -> ViewAction?
}

public protocol StackContent {
    func stackMeasure(axis: StackAxis, in proposedSize: Size, spacing: Int) -> Size
    func stackRender(
        axis: StackAxis,
        alignment: StackAlignment,
        in rect: Rect,
        on frameBuffer: FrameBuffer,
        spacing: Int
    )
    func stackAction(
        at point: Point,
        axis: StackAxis,
        alignment: StackAlignment,
        in rect: Rect,
        spacing: Int
    ) -> ViewAction?
}

extension StackContent where Self: View {
    public func stackMeasure(axis: StackAxis, in proposedSize: Size, spacing: Int) -> Size {
        measure(in: proposedSize)
    }

    public func stackRender(
        axis: StackAxis,
        alignment: StackAlignment,
        in rect: Rect,
        on frameBuffer: FrameBuffer,
        spacing: Int
    ) {
        render(in: rect, on: frameBuffer)
    }

    public func stackAction(
        at point: Point,
        axis: StackAxis,
        alignment: StackAlignment,
        in rect: Rect,
        spacing: Int
    ) -> ViewAction? {
        action(at: point, in: rect)
    }
}
