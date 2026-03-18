import Firmware

public protocol Scene {
    associatedtype Body: View

    var style: SceneStyle { get }
    var body: Body { get }

    mutating func setUp(on board: PrestoBoard)
    mutating func update(on board: PrestoBoard) -> Bool
    mutating func handleAction(_ action: ViewAction, on board: PrestoBoard) -> Bool
    mutating func handleBackgroundTouch(_ touch: TouchPoint, on board: PrestoBoard) -> Bool
}

extension Scene {
    public var style: SceneStyle {
        SceneStyle()
    }

    public mutating func setUp(on board: PrestoBoard) {}

    public mutating func update(on board: PrestoBoard) -> Bool {
        false
    }

    public mutating func handleAction(_ action: ViewAction, on board: PrestoBoard) -> Bool {
        false
    }

    public mutating func handleBackgroundTouch(_ touch: TouchPoint, on board: PrestoBoard) -> Bool {
        false
    }
}
