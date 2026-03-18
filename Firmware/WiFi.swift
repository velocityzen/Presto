public struct WiFiLinkStatus: RawRepresentable, Equatable, Sendable, CustomStringConvertible {
    public let rawValue: Int32

    public init(rawValue: Int32) {
        self.rawValue = rawValue
    }

    public static let down = WiFiLinkStatus(rawValue: 0)
    public static let join = WiFiLinkStatus(rawValue: 1)
    public static let noIP = WiFiLinkStatus(rawValue: 2)
    public static let up = WiFiLinkStatus(rawValue: 3)
    public static let fail = WiFiLinkStatus(rawValue: -1)
    public static let noNetwork = WiFiLinkStatus(rawValue: -2)
    public static let badAuth = WiFiLinkStatus(rawValue: -3)
    public static let timedOut = WiFiLinkStatus(rawValue: -20)

    public var isConnected: Bool {
        rawValue == Self.up.rawValue
    }

    public var isConnecting: Bool {
        rawValue == Self.join.rawValue || rawValue == Self.noIP.rawValue
    }

    public var isFailure: Bool {
        switch rawValue {
        case Self.fail.rawValue, Self.noNetwork.rawValue, Self.badAuth.rawValue,
            Self.timedOut.rawValue:
            return true
        default:
            return false
        }
    }

    public var logMessage: StaticString {
        switch rawValue {
        case Self.join.rawValue:
            return "WIFI JOIN"
        case Self.noIP.rawValue:
            return "WIFI NOIP"
        case Self.up.rawValue:
            return "WIFI UP"
        case Self.fail.rawValue:
            return "WIFI FAIL"
        case Self.noNetwork.rawValue:
            return "WIFI NO NET"
        case Self.badAuth.rawValue:
            return "WIFI AUTH FAIL"
        case Self.timedOut.rawValue:
            return "WIFI TIMEOUT"
        default:
            return "WIFI DOWN"
        }
    }

    public var displayMessage: StaticString {
        switch rawValue {
        case Self.join.rawValue:
            return "WIFI JOIN"
        case Self.noIP.rawValue:
            return "WIFI NO IP"
        case Self.up.rawValue:
            return "WIFI UP"
        case Self.fail.rawValue:
            return "WIFI FAIL"
        case Self.noNetwork.rawValue:
            return "WIFI NO NET"
        case Self.badAuth.rawValue:
            return "WIFI AUTH FAIL"
        case Self.timedOut.rawValue:
            return "WIFI TIMEOUT"
        default:
            return "WIFI DOWN"
        }
    }

    public var description: String {
        switch rawValue {
        case Self.join.rawValue:
            return "WIFI JOIN"
        case Self.noIP.rawValue:
            return "WIFI NO IP"
        case Self.up.rawValue:
            return "WIFI UP"
        case Self.fail.rawValue:
            return "WIFI FAIL"
        case Self.noNetwork.rawValue:
            return "WIFI NO NET"
        case Self.badAuth.rawValue:
            return "WIFI AUTH FAIL"
        case Self.timedOut.rawValue:
            return "WIFI TIMEOUT"
        default:
            return "WIFI DOWN"
        }
    }
}
