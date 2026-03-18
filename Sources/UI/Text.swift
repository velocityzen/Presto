import Firmware

public struct TextStyle {
    public let color: Color
    public let scale: Int

    public init(color: Color = .white, scale: Int = 1) {
        self.color = color
        self.scale = max(1, scale)
    }
}

public struct Text: View, StackContent {
    public let content: StaticString
    public let style: TextStyle

    public init(_ content: StaticString, style: TextStyle = TextStyle()) {
        self.content = content
        self.style = style
    }

    public func foregroundColor(_ color: Color) -> Text {
        Text(content, style: TextStyle(color: color, scale: style.scale))
    }

    public func scale(_ scale: Int) -> Text {
        Text(content, style: TextStyle(color: style.color, scale: scale))
    }

    public func measure(in proposedSize: Size) -> Size {
        Size(width: content.utf8CodeUnitCount * 6 * style.scale, height: 7 * style.scale)
    }

    public func render(in rect: Rect, on frameBuffer: FrameBuffer) {
        frameBuffer.drawText(
            content,
            x: rect.origin.x,
            y: rect.origin.y,
            color: style.color,
            scale: style.scale
        )
    }

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        nil
    }
}
