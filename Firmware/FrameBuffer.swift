#if canImport(FirmwareBSP)
    import FirmwareBSP
#endif

public struct Point: Equatable, Sendable {
    public let x: Int
    public let y: Int

    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }
}

public struct Size: Equatable, Sendable {
    public let width: Int
    public let height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}

public struct Rect: Equatable, Sendable {
    public let origin: Point
    public let size: Size

    public init(x: Int, y: Int, width: Int, height: Int) {
        self.origin = Point(x: x, y: y)
        self.size = Size(width: width, height: height)
    }
}

public struct FrameBuffer {
    public let width: Int
    public let height: Int
    private let pixels: UnsafeMutablePointer<UInt16>

    init(width: Int, height: Int, pixels: UnsafeMutablePointer<UInt16>) {
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    public func fill(_ color: Color) {
        let total = width * height
        for index in 0..<total {
            pixels.advanced(by: index).pointee = color.rgb565
        }
    }

    public func setPixel(x: Int, y: Int, color: Color) {
        guard x >= 0, y >= 0, x < width, y < height else {
            return
        }

        pixels.advanced(by: (y * width) + x).pointee = color.rgb565
    }

    public func setPixelRGB565(x: Int, y: Int, value: UInt16) {
        guard x >= 0, y >= 0, x < width, y < height else {
            return
        }

        pixels.advanced(by: (y * width) + x).pointee = value
    }

    public func fillRect(x: Int, y: Int, width rectWidth: Int, height rectHeight: Int, color: Color)
    {
        guard rectWidth > 0, rectHeight > 0 else {
            return
        }

        let minX = max(0, x)
        let minY = max(0, y)
        let maxX = min(width, x + rectWidth)
        let maxY = min(height, y + rectHeight)

        guard minX < maxX, minY < maxY else {
            return
        }

        for row in minY..<maxY {
            let rowStart = pixels.advanced(by: (row * width) + minX)
            for column in 0..<(maxX - minX) {
                rowStart.advanced(by: column).pointee = color.rgb565
            }
        }
    }

    public func strokeRect(
        x: Int, y: Int, width rectWidth: Int, height rectHeight: Int, color: Color
    ) {
        guard rectWidth > 0, rectHeight > 0 else {
            return
        }

        drawLine(from: Point(x: x, y: y), to: Point(x: x + rectWidth - 1, y: y), color: color)
        drawLine(from: Point(x: x, y: y), to: Point(x: x, y: y + rectHeight - 1), color: color)
        drawLine(
            from: Point(x: x + rectWidth - 1, y: y),
            to: Point(x: x + rectWidth - 1, y: y + rectHeight - 1), color: color)
        drawLine(
            from: Point(x: x, y: y + rectHeight - 1),
            to: Point(x: x + rectWidth - 1, y: y + rectHeight - 1), color: color)
    }

    public func drawLine(from start: Point, to end: Point, color: Color) {
        var x0 = start.x
        var y0 = start.y
        let x1 = end.x
        let y1 = end.y

        let deltaX = abs(x1 - x0)
        let stepX = x0 < x1 ? 1 : -1
        let deltaY = -abs(y1 - y0)
        let stepY = y0 < y1 ? 1 : -1
        var error = deltaX + deltaY

        while true {
            setPixel(x: x0, y: y0, color: color)

            if x0 == x1 && y0 == y1 {
                break
            }

            let error2 = error * 2
            if error2 >= deltaY {
                error += deltaY
                x0 += stepX
            }
            if error2 <= deltaX {
                error += deltaX
                y0 += stepY
            }
        }
    }

    public func drawText(_ text: StaticString, x: Int, y: Int, color: Color, scale: Int = 1) {
        guard scale > 0 else {
            return
        }

        let start = text.utf8Start
        var cursorX = x

        for offset in 0..<text.utf8CodeUnitCount {
            let byte = start.advanced(by: offset).pointee
            drawCharacter(byte, x: cursorX, y: y, color: color, scale: scale)
            cursorX += (6 * scale)
        }
    }

    public func drawCharacter(_ ascii: UInt8, x: Int, y: Int, color: Color, scale: Int = 1) {
        guard scale > 0 else {
            return
        }

        let glyph = Font5x7.glyph(for: ascii)
        for column in 0..<5 {
            let bits = glyph[column]
            for row in 0..<7 {
                if ((bits >> row) & 0x01) == 0x01 {
                    fillRect(
                        x: x + (column * scale),
                        y: y + (row * scale),
                        width: scale,
                        height: scale,
                        color: color
                    )
                }
            }
        }
    }

    public func drawRGB565Image(
        pixels imagePixels: [UInt16],
        x: Int,
        y: Int,
        width imageWidth: Int,
        height imageHeight: Int,
        scale: Int = 1
    ) {
        guard imageWidth > 0, imageHeight > 0, scale > 0 else {
            return
        }

        guard imagePixels.count >= imageWidth * imageHeight else {
            return
        }

        for row in 0..<imageHeight {
            for column in 0..<imageWidth {
                let value = imagePixels[(row * imageWidth) + column]

                if scale == 1 {
                    setPixelRGB565(x: x + column, y: y + row, value: value)
                    continue
                }

                for scaledRow in 0..<scale {
                    for scaledColumn in 0..<scale {
                        setPixelRGB565(
                            x: x + (column * scale) + scaledColumn,
                            y: y + (row * scale) + scaledRow,
                            value: value
                        )
                    }
                }
            }
        }
    }
}

private struct Glyph5x7 {
    let c0: UInt8
    let c1: UInt8
    let c2: UInt8
    let c3: UInt8
    let c4: UInt8

    subscript(index: Int) -> UInt8 {
        switch index {
        case 0:
            return c0
        case 1:
            return c1
        case 2:
            return c2
        case 3:
            return c3
        default:
            return c4
        }
    }
}

private enum Font5x7 {
    static func glyph(for ascii: UInt8) -> Glyph5x7 {
        switch ascii {
        case 32:
            return Glyph5x7(c0: 0x00, c1: 0x00, c2: 0x00, c3: 0x00, c4: 0x00)
        case 45:
            return Glyph5x7(c0: 0x08, c1: 0x08, c2: 0x08, c3: 0x08, c4: 0x08)
        case 46:
            return Glyph5x7(c0: 0x00, c1: 0x60, c2: 0x60, c3: 0x00, c4: 0x00)
        case 48:
            return Glyph5x7(c0: 0x3E, c1: 0x51, c2: 0x49, c3: 0x45, c4: 0x3E)
        case 49:
            return Glyph5x7(c0: 0x00, c1: 0x42, c2: 0x7F, c3: 0x40, c4: 0x00)
        case 50:
            return Glyph5x7(c0: 0x42, c1: 0x61, c2: 0x51, c3: 0x49, c4: 0x46)
        case 51:
            return Glyph5x7(c0: 0x21, c1: 0x41, c2: 0x45, c3: 0x4B, c4: 0x31)
        case 52:
            return Glyph5x7(c0: 0x18, c1: 0x14, c2: 0x12, c3: 0x7F, c4: 0x10)
        case 53:
            return Glyph5x7(c0: 0x27, c1: 0x45, c2: 0x45, c3: 0x45, c4: 0x39)
        case 54:
            return Glyph5x7(c0: 0x3C, c1: 0x4A, c2: 0x49, c3: 0x49, c4: 0x30)
        case 55:
            return Glyph5x7(c0: 0x01, c1: 0x71, c2: 0x09, c3: 0x05, c4: 0x03)
        case 56:
            return Glyph5x7(c0: 0x36, c1: 0x49, c2: 0x49, c3: 0x49, c4: 0x36)
        case 57:
            return Glyph5x7(c0: 0x06, c1: 0x49, c2: 0x49, c3: 0x29, c4: 0x1E)
        case 58:
            return Glyph5x7(c0: 0x00, c1: 0x36, c2: 0x36, c3: 0x00, c4: 0x00)
        case 65:
            return Glyph5x7(c0: 0x7E, c1: 0x11, c2: 0x11, c3: 0x11, c4: 0x7E)
        case 66:
            return Glyph5x7(c0: 0x7F, c1: 0x49, c2: 0x49, c3: 0x49, c4: 0x36)
        case 67:
            return Glyph5x7(c0: 0x3E, c1: 0x41, c2: 0x41, c3: 0x41, c4: 0x22)
        case 68:
            return Glyph5x7(c0: 0x7F, c1: 0x41, c2: 0x41, c3: 0x22, c4: 0x1C)
        case 69:
            return Glyph5x7(c0: 0x7F, c1: 0x49, c2: 0x49, c3: 0x49, c4: 0x41)
        case 70:
            return Glyph5x7(c0: 0x7F, c1: 0x09, c2: 0x09, c3: 0x09, c4: 0x01)
        case 71:
            return Glyph5x7(c0: 0x3E, c1: 0x41, c2: 0x49, c3: 0x49, c4: 0x7A)
        case 72:
            return Glyph5x7(c0: 0x7F, c1: 0x08, c2: 0x08, c3: 0x08, c4: 0x7F)
        case 73:
            return Glyph5x7(c0: 0x00, c1: 0x41, c2: 0x7F, c3: 0x41, c4: 0x00)
        case 74:
            return Glyph5x7(c0: 0x20, c1: 0x40, c2: 0x41, c3: 0x3F, c4: 0x01)
        case 75:
            return Glyph5x7(c0: 0x7F, c1: 0x08, c2: 0x14, c3: 0x22, c4: 0x41)
        case 76:
            return Glyph5x7(c0: 0x7F, c1: 0x40, c2: 0x40, c3: 0x40, c4: 0x40)
        case 77:
            return Glyph5x7(c0: 0x7F, c1: 0x02, c2: 0x0C, c3: 0x02, c4: 0x7F)
        case 78:
            return Glyph5x7(c0: 0x7F, c1: 0x04, c2: 0x08, c3: 0x10, c4: 0x7F)
        case 79:
            return Glyph5x7(c0: 0x3E, c1: 0x41, c2: 0x41, c3: 0x41, c4: 0x3E)
        case 80:
            return Glyph5x7(c0: 0x7F, c1: 0x09, c2: 0x09, c3: 0x09, c4: 0x06)
        case 81:
            return Glyph5x7(c0: 0x3E, c1: 0x41, c2: 0x51, c3: 0x21, c4: 0x5E)
        case 82:
            return Glyph5x7(c0: 0x7F, c1: 0x09, c2: 0x19, c3: 0x29, c4: 0x46)
        case 83:
            return Glyph5x7(c0: 0x46, c1: 0x49, c2: 0x49, c3: 0x49, c4: 0x31)
        case 84:
            return Glyph5x7(c0: 0x01, c1: 0x01, c2: 0x7F, c3: 0x01, c4: 0x01)
        case 85:
            return Glyph5x7(c0: 0x3F, c1: 0x40, c2: 0x40, c3: 0x40, c4: 0x3F)
        case 86:
            return Glyph5x7(c0: 0x1F, c1: 0x20, c2: 0x40, c3: 0x20, c4: 0x1F)
        case 87:
            return Glyph5x7(c0: 0x3F, c1: 0x40, c2: 0x38, c3: 0x40, c4: 0x3F)
        case 88:
            return Glyph5x7(c0: 0x63, c1: 0x14, c2: 0x08, c3: 0x14, c4: 0x63)
        case 89:
            return Glyph5x7(c0: 0x07, c1: 0x08, c2: 0x70, c3: 0x08, c4: 0x07)
        case 90:
            return Glyph5x7(c0: 0x61, c1: 0x51, c2: 0x49, c3: 0x45, c4: 0x43)
        default:
            return Glyph5x7(c0: 0x7F, c1: 0x49, c2: 0x49, c3: 0x49, c4: 0x7F)
        }
    }
}
