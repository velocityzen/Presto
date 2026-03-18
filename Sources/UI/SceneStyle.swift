import Firmware

public struct SceneStyle {
    public let backgroundColor: Color
    public let borderColor: Color?
    public let contentInset: Int
    public let backlight: UInt8
    public let ledColor: Color?
    public let touchIndicatorColor: Color?
    public let frameDelayMilliseconds: UInt32

    public init(
        backgroundColor: Color = .black,
        borderColor: Color? = nil,
        contentInset: Int = 8,
        backlight: UInt8 = 224,
        ledColor: Color? = nil,
        touchIndicatorColor: Color? = nil,
        frameDelayMilliseconds: UInt32 = 16
    ) {
        self.backgroundColor = backgroundColor
        self.borderColor = borderColor
        self.contentInset = max(0, contentInset)
        self.backlight = backlight
        self.ledColor = ledColor
        self.touchIndicatorColor = touchIndicatorColor
        self.frameDelayMilliseconds = frameDelayMilliseconds
    }
}
