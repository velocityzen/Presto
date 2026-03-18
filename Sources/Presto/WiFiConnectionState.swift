import Firmware

enum WiFiBootState: CustomStringConvertible {
    case off
    case ready
    case noConfiguration
    case initializationFailed

    var description: String {
        switch self {
        case .off:
            return "WIFI OFF"
        case .ready:
            return "WIFI READY"
        case .noConfiguration:
            return "WIFI NO CFG"
        case .initializationFailed:
            return "WIFI INIT FAIL"
        }
    }

    var logMessage: StaticString {
        switch self {
        case .off:
            return "WIFI OFF"
        case .ready:
            return "WIFI READY"
        case .noConfiguration:
            return "WIFI NO CFG"
        case .initializationFailed:
            return "WIFI INIT FAIL"
        }
    }

    var displayMessage: StaticString {
        switch self {
        case .off:
            return "WIFI OFF"
        case .ready:
            return "WIFI READY"
        case .noConfiguration:
            return "SET WIFI CFG"
        case .initializationFailed:
            return "WIFI INIT FAIL"
        }
    }
}

struct WiFiStatusChange {
    let status: WiFiLinkStatus
    let completedConnectAttempt: Bool
}

struct WiFiConnectionState {
    private(set) var bootState = WiFiBootState.off
    private(set) var isRadioReady = false
    private(set) var canConnect = false
    private(set) var status = WiFiLinkStatus.down
    private(set) var isConnectInFlight = false
    private(set) var hasStartedConnectionFlow = false

    var statusMessage: StaticString {
        if bootState == .ready {
            if hasStartedConnectionFlow {
                return status.displayMessage
            }

            return bootState.displayMessage
        }

        return bootState.displayMessage
    }

    var requestReady: Bool {
        status.isConnected
    }

    mutating func bootstrap(on board: PrestoBoard) -> WiFiBootState {
        isRadioReady = board.initializeWiFi()
        canConnect = isRadioReady && WiFiConfiguration.isConfigured
        status = .down
        isConnectInFlight = false
        hasStartedConnectionFlow = false

        if isRadioReady {
            if canConnect {
                bootState = .ready
                return bootState
            }

            bootState = .noConfiguration
            return bootState
        }

        bootState = .initializationFailed
        return bootState
    }

    mutating func poll(on board: PrestoBoard) -> WiFiStatusChange? {
        board.pollWiFi()

        guard canConnect else {
            return nil
        }

        let newStatus = board.wifiLinkStatus()
        guard newStatus != status else {
            return nil
        }

        let wasConnecting = isConnectInFlight
        status = newStatus
        isConnectInFlight = newStatus.isConnecting
        hasStartedConnectionFlow = true

        return WiFiStatusChange(
            status: newStatus,
            completedConnectAttempt: wasConnecting && !isConnectInFlight
        )
    }

    mutating func prepareToConnect() {
        guard canConnect else {
            return
        }

        status = .join
        isConnectInFlight = true
        hasStartedConnectionFlow = true
    }

    mutating func beginConnection(on board: PrestoBoard) -> WiFiStatusChange {
        let newStatus = board.connectWiFi(
            ssid: WiFiConfiguration.ssid,
            password: WiFiConfiguration.password,
            timeoutMs: WiFiConfiguration.connectionTimeoutMilliseconds
        )

        status = newStatus
        isConnectInFlight = newStatus.isConnecting
        hasStartedConnectionFlow = true

        return WiFiStatusChange(
            status: newStatus,
            completedConnectAttempt: !isConnectInFlight
        )
    }
}
