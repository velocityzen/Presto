import Firmware

public enum SceneHost {
    public static func run<Content: Scene>(_ scene: Content) -> Never {
        var scene = scene
        let board = PrestoBoard()

        guard let frameBuffer = board.frameBuffer else {
            DebugConsole.log("NO FRAMEBUFFER")
            parkForever(on: board)
        }

        board.initialize()
        board.setBacklight(scene.style.backlight)
        DebugConsole.log("BOOT")

        scene.setUp(on: board)
        var currentTouch: TouchPoint? = nil

        render(scene, on: board, frameBuffer: frameBuffer, touch: nil)

        while true {
            var needsRender = scene.update(on: board)
            let nextTouch = board.pollTouch()
            let touchBegan = currentTouch == nil && nextTouch != nil

            if nextTouch != currentTouch {
                needsRender = true
            }

            if touchBegan, let touch = nextTouch {
                let root = scene.body
                let point = Point(x: touch.x, y: touch.y)
                let contentRect = sceneRect(for: frameBuffer, style: scene.style)

                if let action = root.action(at: point, in: contentRect) {
                    needsRender = scene.handleAction(action, on: board) || needsRender
                } else {
                    needsRender = scene.handleBackgroundTouch(touch, on: board) || needsRender
                }
            }

            currentTouch = nextTouch

            if needsRender {
                render(scene, on: board, frameBuffer: frameBuffer, touch: currentTouch)
            }

            board.delay(milliseconds: scene.style.frameDelayMilliseconds)
        }
    }

    private static func render<Content: Scene>(
        _ scene: Content,
        on board: PrestoBoard,
        frameBuffer: FrameBuffer,
        touch: TouchPoint?
    ) {
        let style = scene.style
        let contentRect = sceneRect(for: frameBuffer, style: style)

        frameBuffer.fill(style.backgroundColor)

        if let borderColor = style.borderColor {
            frameBuffer.strokeRect(
                x: contentRect.origin.x,
                y: contentRect.origin.y,
                width: contentRect.size.width,
                height: contentRect.size.height,
                color: borderColor
            )
        }

        scene.body.render(in: contentRect, on: frameBuffer)

        if let ledColor = style.ledColor {
            board.setAllLEDs(ledColor)
        }

        if let touch, let touchIndicatorColor = style.touchIndicatorColor {
            frameBuffer.fillRect(
                x: touch.x - 4,
                y: touch.y - 4,
                width: 8,
                height: 8,
                color: touchIndicatorColor
            )
        }
    }

    private static func sceneRect(for frameBuffer: FrameBuffer, style: SceneStyle) -> Rect {
        let inset = style.contentInset
        return Rect(
            x: inset,
            y: inset,
            width: max(0, frameBuffer.width - (inset * 2)),
            height: max(0, frameBuffer.height - (inset * 2))
        )
    }

    private static func parkForever(on board: PrestoBoard) -> Never {
        while true {
            board.delay(milliseconds: 1000)
        }
    }
}
