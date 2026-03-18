public struct TouchPoint: Equatable, Sendable {
    public let x: Int
    public let y: Int
    public let pressure: UInt8

    public init(x: Int, y: Int, pressure: UInt8) {
        self.x = x
        self.y = y
        self.pressure = pressure
    }
}
