import Firmware

public struct ImageData: Sendable {
    public let width: Int
    public let height: Int
    public let pixels: [UInt16]

    public init(width: Int, height: Int, pixels: [UInt16]) {
        self.width = max(0, width)
        self.height = max(0, height)
        self.pixels = pixels
    }

    public init(width: Int, height: Int, colors: [Color]) {
        self.width = max(0, width)
        self.height = max(0, height)
        var pixels: [UInt16] = []
        pixels.reserveCapacity(colors.count)

        for color in colors {
            pixels.append(color.rgb565)
        }

        self.pixels = pixels
    }
}

public struct Image: View, StackContent {
    public let data: ImageData
    public let scale: Int

    public init(_ data: ImageData, scale: Int = 1) {
        self.data = data
        self.scale = max(1, scale)
    }

    public func scale(_ scale: Int) -> Image {
        Image(data, scale: scale)
    }

    public func measure(in proposedSize: Size) -> Size {
        Size(width: data.width * scale, height: data.height * scale)
    }

    public func render(in rect: Rect, on frameBuffer: FrameBuffer) {
        frameBuffer.drawRGB565Image(
            pixels: data.pixels,
            x: rect.origin.x,
            y: rect.origin.y,
            width: data.width,
            height: data.height,
            scale: scale
        )
    }

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        nil
    }
}
