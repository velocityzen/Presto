# PrestoUI

This folder contains the small UI layer used by the app firmware.

## Goals

- Keep the API SwiftUI-like where it helps.
- Keep the implementation static and predictable for Embedded Swift.
- Avoid runtime-heavy features such as protocol existentials, heap-driven view trees, or reflection.

## Current Files

- `ViewSupport.swift`: core `View`, `StackContent`, `StackAxis`, `StackAlignment`, and `ViewAction`.
- `AnyStackContent.swift`: concrete stack-content wrapper used to keep conditional builder output simple.
- `ViewBuilder.swift`: result-builder support and generic tuple plus conditional view plumbing.
- `LayoutSupport.swift`: shared stack layout math and rectangle hit-testing helpers.
- `SceneStyle.swift`: scene-wide appearance and render timing configuration.
- `Scene.swift`: scene protocol for board-driven UI state and view composition.
- `EmbeddedApp.swift`: SwiftUI-like app entrypoint protocol that boots a scene.
- `SceneHost.swift`: board runtime that owns the render loop, touch polling, and framebuffer drawing.
- `Frame.swift`: fixed-size and fill-size layout wrapper with alignment.
- `Image.swift`: raw RGB565 image view for small embedded assets.
- `Text.swift`: text drawing and text style.
- `Button.swift`: button style, drawing, and touch action dispatch.
- `VStack.swift`: vertical stack container.
- `HStack.swift`: horizontal stack container.

## Tests

The host-side UI suite lives in `Tests/UITests` and uses Swift Testing.

Use it for layout and hit-testing regressions:

```bash
swift test
```

The current tests cover:

- `VStack` and `HStack` measurement and alignment
- `.frame(...)` sizing and aligned hit-testing
- `Text`, `Badge`, `Button`, and `Image` measurement
- `@ViewBuilder` `if` / `else` layout behavior

## Rules For New Components

- Put each public component in its own file.
- `import Firmware` in files that use `Color`, `Rect`, `Point`, `Size`, or `FrameBuffer`.
- Prefer value types only. Use `struct` unless there is a very strong reason not to.
- Do not use `[any View]`, `any View`, or protocol-typed storage. Embedded Swift rejects that pattern here.
- Keep layout deterministic. `measure(in:)` should return the same result for the same input.
- Keep rendering side effects local to `render(in:on:)`.
- If the component can be used inside `VStack` or `HStack`, conform it to both `View` and `StackContent`.

## Component Pattern

For most leaf components:

```swift
import Firmware

public struct Badge: View, StackContent {
    public let title: StaticString
    public let fill: Color

    public init(_ title: StaticString, fill: Color) {
        self.title = title
        self.fill = fill
    }

    public func measure(in proposedSize: Size) -> Size {
        Size(width: title.utf8CodeUnitCount * 6 + 12, height: 16)
    }

    public func render(in rect: Rect, on frameBuffer: FrameBuffer) {
        frameBuffer.fillRect(
            x: rect.origin.x,
            y: rect.origin.y,
            width: rect.size.width,
            height: rect.size.height,
            color: fill
        )
        frameBuffer.drawText(title, x: rect.origin.x + 6, y: rect.origin.y + 5, color: .black)
    }

    public func action(at point: Point, in rect: Rect) -> ViewAction? {
        nil
    }
}
```

## Interactive Components

If the component should respond to touch:

- return a non-`nil` `ViewAction` from `action(at:in:)` when the touch is inside the active region
- keep the action payload simple, usually a small enum raw value from the app target
- use the shared `rect.contains(point)` helper from `LayoutSupport.swift`

`Button.swift` is the reference implementation.

Normal Swift `if` / `else` composition is supported through `@ViewBuilder`:

```swift
if state.showsButton {
    Button("CONNECT", action: actionID)
} else {
    Spacer(height: 28)
}
```

The builder lowers conditional branches into `AnyStackContent` so the app can keep plain `if` / `else` syntax without growing another generic conditional type at each branch.

## Image Assets

`Image.swift` expects raw RGB565 pixel data in display byte order, matching `Color.rgb565`.

For small embedded assets, the most convenient form is usually:

```swift
let icon = ImageData(
    width: 2,
    height: 2,
    colors: [
        .white, .black,
        .black, .white,
    ]
)

Image(icon)
    .scale(4)
```

Use the `pixels:` initializer if you already have raw RGB565 values.

## Scene Pattern

For board apps, prefer the `EmbeddedApp` / `Scene` runtime instead of writing the `while true` loop in the app target.

Use this shape:

```swift
@main
struct App: EmbeddedApp {
    static var body: DemoScene {
        DemoScene()
    }
}

private struct DemoScene: Scene {
    var style: SceneStyle {
        SceneStyle(backgroundColor: .black, borderColor: .white)
    }

    var body: some View {
        VStack {
            Text("HELLO")
        }
    }

    mutating func setUp(on board: PrestoBoard) {
        DebugConsole.log("BOOTED")
    }
}
```

`SceneHost` handles:
- board initialization
- backlight configuration
- the render loop
- touch polling and action hit-testing
- drawing the scene body into the framebuffer
- optional touch overlays and LED updates from `SceneStyle`

## Layout Components

If you are building a container:

- store child content generically, for example `Content: StackContent`
- use `@ViewBuilder` in the initializer
- delegate layout and hit-testing through `stackMeasure`, `stackRender`, and `stackAction`
- reuse the helpers in `LayoutSupport.swift` instead of copying layout math

`VStack.swift` and `HStack.swift` are the reference implementations.

`Frame.swift` is the reference wrapper for view-local layout. Use it when a child should align itself inside a larger region instead of inheriting the stack's default cross-axis placement.

Examples:

```swift
Text("LEFT")
    .frame(maxWidth: true, alignment: .leading)

Button("CONNECT", action: actionID)
    .frame(width: 152, height: 28, alignment: .center)

Badge("READY")
    .frame(maxWidth: true, alignment: .trailing)
```

## Embedded Swift Constraints

- Do not introduce Foundation.
- Do not depend on dynamic casting or reflection.
- Avoid string-heavy runtime work on every frame.
- Prefer `StaticString` for labels unless there is a real need for dynamic text.
- Keep allocations and temporary objects low in the render path.
- Keep scene trees fairly shallow. The current Embedded Swift toolchain here still has limits with larger nested generic view trees, so prefer small containers and pragmatic wrappers when needed.

## Suggested Process

1. Add the new component in its own file under `Sources/UI`.
2. Follow the existing `View` and `StackContent` pattern.
3. Use it from `Sources/Presto/App.swift`.
4. Run `bash build.sh`.
5. If the component affects touch behavior or layout, flash and test on-device.
