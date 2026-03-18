import Firmware

public struct BadgeStyle {
    public let fillColor: Color
    public let textColor: Color
    public let borderColor: Color
    public let minimumWidth: Int
    public let minimumHeight: Int
    public let horizontalPadding: Int
    public let verticalPadding: Int
    public let labelScale: Int

    public init(
        fillColor: Color = .black,
        textColor: Color = .white,
        borderColor: Color = .white,
        minimumWidth: Int = 0,
        minimumHeight: Int = 0,
        horizontalPadding: Int = 7,
        verticalPadding: Int = 5,
        labelScale: Int = 1
    ) {
        self.fillColor = fillColor
        self.textColor = textColor
        self.borderColor = borderColor
        self.minimumWidth = max(0, minimumWidth)
        self.minimumHeight = max(0, minimumHeight)
        self.horizontalPadding = max(0, horizontalPadding)
        self.verticalPadding = max(0, verticalPadding)
        self.labelScale = max(1, labelScale)
    }
}

public struct Badge: View, StackContent {
    public let label: StaticString
    public let style: BadgeStyle

    public init(_ label: StaticString, style: BadgeStyle = BadgeStyle()) {
        self.label = label
        self.style = style
    }

    public func badgeStyle(_ style: BadgeStyle) -> Badge {
        Badge(label, style: style)
    }

    public func measure(in proposedSize: Size) -> Size {
        let labelWidth = label.utf8CodeUnitCount * 6 * style.labelScale
        let labelHeight = 7 * style.labelScale
        return Size(
            width: max(style.minimumWidth, labelWidth + (style.horizontalPadding * 2)),
            height: max(style.minimumHeight, labelHeight + (style.verticalPadding * 2))
        )
    }

    public func render(in rect: Rect, on frameBuffer: FrameBuffer) {
        frameBuffer.fillRect(
            x: rect.origin.x,
            y: rect.origin.y,
            width: rect.size.width,
            height: rect.size.height,
            color: style.fillColor
        )
        frameBuffer.strokeRect(
            x: rect.origin.x,
            y: rect.origin.y,
            width: rect.size.width,
            height: rect.size.height,
            color: style.borderColor
        )

        let labelWidth = label.utf8CodeUnitCount * 6 * style.labelScale
        let labelHeight = 7 * style.labelScale
        let labelX = rect.origin.x + max(0, (rect.size.width - labelWidth) / 2)
        let labelY = rect.origin.y + max(0, (rect.size.height - labelHeight) / 2)
        frameBuffer.drawText(
            label,
            x: labelX,
            y: labelY,
            color: style.textColor,
            scale: style.labelScale
        )
    }

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        nil
    }
}
