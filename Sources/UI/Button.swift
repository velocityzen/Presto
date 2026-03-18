import Firmware

public struct ButtonStyle {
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
        horizontalPadding: Int = 10,
        verticalPadding: Int = 10,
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

private enum ButtonLabelStorage<Label: View> {
    case title(StaticString)
    case custom(Label)
}

public struct Button<Label: View>: View, StackContent {
    private let label: ButtonLabelStorage<Label>
    public let actionID: ViewAction
    public let style: ButtonStyle
    public let isEnabled: Bool

    public init(
        _ title: StaticString,
        action: @autoclosure () -> ViewAction,
        style: ButtonStyle = ButtonStyle(),
        isEnabled: Bool = true
    ) where Label == EmptyView {
        self.init(
            label: .title(title),
            actionID: action(),
            style: style,
            isEnabled: isEnabled
        )
    }

    public init(
        action: @autoclosure () -> ViewAction,
        style: ButtonStyle = ButtonStyle(),
        isEnabled: Bool = true,
        label: () -> Label
    ) {
        self.init(
            label: .custom(label()),
            actionID: action(),
            style: style,
            isEnabled: isEnabled
        )
    }

    private init(
        label: ButtonLabelStorage<Label>,
        actionID: ViewAction,
        style: ButtonStyle,
        isEnabled: Bool
    ) {
        self.label = label
        self.actionID = actionID
        self.style = style
        self.isEnabled = isEnabled
    }

    public func buttonStyle(_ style: ButtonStyle) -> Button<Label> {
        Button(label: label, actionID: actionID, style: style, isEnabled: isEnabled)
    }

    public func disabled(_ disabled: Bool) -> Button<Label> {
        Button(label: label, actionID: actionID, style: style, isEnabled: !disabled)
    }

    public func measure(in proposedSize: Size) -> Size {
        let labelSize = measuredLabelSize(in: proposedSize)
        return Size(
            width: max(style.minimumWidth, labelSize.width + (style.horizontalPadding * 2)),
            height: max(style.minimumHeight, labelSize.height + (style.verticalPadding * 2))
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

        let labelSize = measuredLabelSize(in: rect.size)
        let labelRect = Rect(
            x: rect.origin.x + max(0, (rect.size.width - labelSize.width) / 2),
            y: rect.origin.y + max(0, (rect.size.height - labelSize.height) / 2),
            width: labelSize.width,
            height: labelSize.height
        )
        renderLabel(in: labelRect, on: frameBuffer)
    }

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        guard isEnabled, rect.contains(point) else {
            return nil
        }

        return actionID
    }

    private func measuredLabelSize(in proposedSize: Size) -> Size {
        switch label {
        case .title(let title):
            return Size(
                width: title.utf8CodeUnitCount * 6 * style.labelScale,
                height: 7 * style.labelScale
            )
        case .custom(let label):
            let labelProposedSize = Size(
                width: max(0, proposedSize.width - (style.horizontalPadding * 2)),
                height: max(0, proposedSize.height - (style.verticalPadding * 2))
            )
            return label.measure(in: labelProposedSize)
        }
    }

    private func renderLabel(in rect: Rect, on frameBuffer: FrameBuffer) {
        switch label {
        case .title(let title):
            frameBuffer.drawText(
                title,
                x: rect.origin.x,
                y: rect.origin.y,
                color: style.textColor,
                scale: style.labelScale
            )
        case .custom(let label):
            label.render(in: rect, on: frameBuffer)
        }
    }
}
