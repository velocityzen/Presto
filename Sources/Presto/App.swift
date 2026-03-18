import Firmware
import PrestoUI

@main
struct App: EmbeddedApp {
    static var body: PrestoScene {
        PrestoScene()
    }
}

struct PrestoScene: Scene {
    private struct PaletteEntry {
        let color: Color
        let textColor: Color
        let logMessage: StaticString
    }

    private struct BannerStyle {
        let fillColor: Color
        let textColor: Color
        let borderColor: Color
    }

    private enum SceneAction: UInt16 {
        case connectWiFi = 1
    }

    private static let palette: [PaletteEntry] = [
        PaletteEntry(color: .pimoroniBlue, textColor: .white, logMessage: "FRAME BLUE"),
        PaletteEntry(color: .orange, textColor: .black, logMessage: "FRAME ORANGE"),
        PaletteEntry(color: .cyan, textColor: .black, logMessage: "FRAME CYAN"),
        PaletteEntry(color: .white, textColor: .black, logMessage: "FRAME WHITE"),
    ]

    private var wifi = WiFiConnectionState()
    private var random = RandomIndex(state: 0xC0FF_EE11)
    private var currentIndex = 0

    private var currentPalette: PaletteEntry {
        Self.palette[currentIndex]
    }

    var style: SceneStyle {
        SceneStyle(
            backgroundColor: currentPalette.color,
            borderColor: .black,
            contentInset: 8,
            backlight: 224,
            ledColor: currentPalette.color,
            touchIndicatorColor: .orange,
            frameDelayMilliseconds: 16
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(height: 26)
            makeTitleView()
                .frame(maxWidth: true, alignment: .center)
            Spacer(height: 44)
            makeStatusBadge()
                .frame(maxWidth: true, alignment: .center)
            Spacer(height: 18)
            VStack(alignment: .leading, spacing: 0) {
                if wifi.canConnect {
                    makeButtonView().frame(maxWidth: true, alignment: .center)
                } else {
                    Spacer(height: 28)
                }
                Spacer(height: 8)
                makeFooterView().frame(maxWidth: true, alignment: .center)
            }
        }
    }

    mutating func setUp(on board: PrestoBoard) {
        let wifiBootState = wifi.bootstrap(on: board)
        DebugConsole.log(wifiBootState.logMessage)
        DebugConsole.log(currentPalette.logMessage)
    }

    mutating func update(on board: PrestoBoard) -> Bool {
        guard let change = wifi.poll(on: board) else {
            return false
        }

        if change.status.isConnected {
            board.logWiFiUpStatus()
        } else {
            DebugConsole.log(change.status.logMessage)
        }

        if change.completedConnectAttempt {
            board.tone(
                frequencyHz: change.status.isConnected ? 1320 : 440,
                durationMs: 100
            )
        }

        return true
    }

    mutating func handleAction(_ action: ViewAction, on board: PrestoBoard) -> Bool {
        guard action == SceneAction.connectWiFi.rawValue else {
            return false
        }

        guard wifi.canConnect && !wifi.isConnectInFlight else {
            return false
        }

        wifi.prepareToConnect()
        DebugConsole.log("WIFI BTN")

        let connectChange = wifi.beginConnection(on: board)
        if connectChange.status.isConnected {
            board.logWiFiUpStatus()
        } else {
            DebugConsole.log(connectChange.status.logMessage)
        }

        if connectChange.completedConnectAttempt {
            board.tone(
                frequencyHz: connectChange.status.isConnected ? 1320 : 440,
                durationMs: 100
            )
        }

        return true
    }

    mutating func handleBackgroundTouch(_ touch: TouchPoint, on board: PrestoBoard) -> Bool {
        currentIndex = random.nextIndex(
            upperBound: Self.palette.count,
            entropy: UInt32(
                truncatingIfNeeded: (touch.x << 16) ^ touch.y ^ Int(touch.pressure)
            ),
            avoiding: currentIndex
        )

        DebugConsole.log(currentPalette.logMessage)
        DebugConsole.log("TOUCH")
        board.tone(frequencyHz: 880, durationMs: 80)
        return true
    }

    private func makeTitleView() -> some View & StackContent {
        VStack(alignment: .center, spacing: 33) {
            Text("SWIFT").foregroundColor(.black).scale(3)
            Text("PRESTO").foregroundColor(currentPalette.textColor).scale(3)
        }
    }

    private func makeStatusBadge() -> some View & StackContent {
        let badgeStyle = badgeStyle(from: wifiBannerStyle(for: wifi.status))
        return Badge(wifi.statusMessage).badgeStyle(badgeStyle)
    }

    private func makeButtonView() -> Button<Text> {
        let buttonStyle = buttonStyle(
            from: wifiButtonStyle(
                for: wifi.status,
                isConnecting: wifi.isConnectInFlight
            )
        )
        let buttonLabel = wifiButtonLabel(for: wifi.status, isConnecting: wifi.isConnectInFlight)
        return Button(action: SceneAction.connectWiFi.rawValue) {
            Text(buttonLabel)
                .foregroundColor(buttonStyle.textColor)
                .scale(buttonStyle.labelScale)
        }
        .buttonStyle(buttonStyle)
        .disabled(wifi.isConnectInFlight)
    }

    private func makeFooterView() -> some View & StackContent {
        HStack(alignment: .center, spacing: 6) {
            Text("TAP").foregroundColor(.black)
            Text("BG").foregroundColor(.black)
            Text("FOR").foregroundColor(.black)
            Text("COLOR").foregroundColor(.black)
        }
    }

    private func wifiBannerStyle(for status: WiFiLinkStatus) -> BannerStyle {
        switch status.rawValue {
        case WiFiLinkStatus.up.rawValue:
            return BannerStyle(fillColor: .green, textColor: .black, borderColor: .black)
        case WiFiLinkStatus.join.rawValue, WiFiLinkStatus.noIP.rawValue:
            return BannerStyle(fillColor: .orange, textColor: .black, borderColor: .black)
        case WiFiLinkStatus.fail.rawValue, WiFiLinkStatus.noNetwork.rawValue,
            WiFiLinkStatus.badAuth.rawValue, WiFiLinkStatus.timedOut.rawValue:
            return BannerStyle(fillColor: .red, textColor: .white, borderColor: .white)
        default:
            return BannerStyle(fillColor: .black, textColor: .white, borderColor: .white)
        }
    }

    private func wifiButtonStyle(
        for status: WiFiLinkStatus,
        isConnecting: Bool
    ) -> BannerStyle {
        if isConnecting {
            return BannerStyle(fillColor: .gray, textColor: .white, borderColor: .black)
        }

        switch status.rawValue {
        case WiFiLinkStatus.up.rawValue:
            return BannerStyle(fillColor: .green, textColor: .black, borderColor: .black)
        case WiFiLinkStatus.fail.rawValue, WiFiLinkStatus.noNetwork.rawValue,
            WiFiLinkStatus.badAuth.rawValue, WiFiLinkStatus.timedOut.rawValue:
            return BannerStyle(fillColor: .red, textColor: .white, borderColor: .white)
        default:
            return BannerStyle(fillColor: .black, textColor: .white, borderColor: .white)
        }
    }

    private func buttonStyle(from style: BannerStyle) -> ButtonStyle {
        ButtonStyle(
            fillColor: style.fillColor,
            textColor: style.textColor,
            borderColor: style.borderColor,
            minimumWidth: 152,
            minimumHeight: 28,
            horizontalPadding: 10,
            verticalPadding: 10,
            labelScale: 1
        )
    }

    private func badgeStyle(from style: BannerStyle) -> BadgeStyle {
        BadgeStyle(
            fillColor: style.fillColor,
            textColor: style.textColor,
            borderColor: style.borderColor,
            minimumWidth: 0,
            minimumHeight: 16,
            horizontalPadding: 7,
            verticalPadding: 5,
            labelScale: 1
        )
    }

    private func wifiButtonLabel(
        for status: WiFiLinkStatus,
        isConnecting: Bool
    ) -> StaticString {
        if isConnecting {
            return "CONNECTING"
        }

        switch status.rawValue {
        case WiFiLinkStatus.up.rawValue:
            return "RECONNECT"
        case WiFiLinkStatus.fail.rawValue, WiFiLinkStatus.noNetwork.rawValue,
            WiFiLinkStatus.badAuth.rawValue, WiFiLinkStatus.timedOut.rawValue:
            return "RETRY WIFI"
        default:
            return "CONNECT WIFI"
        }
    }
}

private struct RandomIndex {
    private var state: UInt32

    init(state: UInt32) {
        self.state = state
    }

    mutating func nextIndex(upperBound: Int, entropy: UInt32, avoiding currentIndex: Int) -> Int {
        guard upperBound > 1 else {
            return 0
        }

        state ^= entropy &+ 0x9E37_79B9
        state = state &* 1_664_525 &+ 1_013_904_223

        var index = Int(state % UInt32(upperBound))
        if index == currentIndex {
            index = (index + 1) % upperBound
        }

        return index
    }
}
