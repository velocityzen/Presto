# Presto

Embedded Swift firmware package for Pimoroni Presto.

The repo root is the only package you build. `Sources/Presto` is the application that runs on the board. `Firmware/` contains the board-facing Swift API, the BSP, and the local build harness used to turn the Swift static library into a flashable UF2.

## Layout

- `Package.swift`: the only package manifest.
- `build.sh`: root build and flash helper.
- `Sources/Presto`: application code for the board firmware.
- `Sources/UI`: small SwiftUI-style UI layer used by the app.
- `Sources/UI/UI.md`: notes on adding new UI components.
- `Tests/UITests`: Swift Testing-based host-side UI layout and control tests.
- `Firmware`: reusable board-facing Swift API used by the app.
- `Firmware/BSP`: C++ board support and hardware drivers.
- `Firmware/BuildSupport/CMakeHarness`: local finalization harness that links the Swift static library with Pico SDK libraries and emits ELF/UF2 output.

## Where To Work

If you are changing app behavior, start in `Sources/Presto/App.swift`.

The app-local Wi-Fi flow is split into focused files:
- `Sources/Presto/WiFiConnectionState.swift`: connection state and state transitions
- `Sources/Presto/HTTPRequest.swift`: lightweight HTTP request modeling
- `Sources/Presto/JSONValue.swift`: lightweight JSON encoding helpers

The app entrypoint now follows a small SwiftUI-like runtime:
- `Sources/UI/EmbeddedApp.swift`: app boot protocol
- `Sources/UI/Scene.swift`: scene protocol
- `Sources/UI/SceneHost.swift`: board/runtime loop
- `Sources/Presto/App.swift`: the concrete scene and app behavior

If you are changing reusable device-facing Swift code, work in `Firmware`.

If you are changing UI primitives, work in `Sources/UI`.

The current app UI is built from the local view layer and scene runtime in `Sources/UI` rather than a hand-written `while true` loop in the app target. The view layer is intentionally small and static so it compiles cleanly under Embedded Swift.
It now includes a simple `.frame(...)` wrapper for fixed sizing, fill-width/fill-height layout, leading/center/trailing style alignment inside a parent region, normal `if` / `else` composition through `@ViewBuilder`, and a small `Image` view for raw RGB565 assets. Conditional branches are lowered into a concrete wrapper so the app can keep SwiftUI-like syntax without reintroducing the previous compiler failure.

If you are changing board bring-up or hardware drivers, work in `Firmware/BSP`.

## Build

The helper script prefers the Swift.org toolchain selected by `swiftly` and falls back to the installed `swift` toolchain otherwise. The shared setup here targets Swift `6.2.4`.

The script will auto-bootstrap the Pico SDK bundle into:

```text
.build/pico-sdk-bundle
```

You can override that with `PICO_SDK_BUNDLE_PATH=/path/to/pico-sdk-bundle`.

Build the firmware from the repo root:

```bash
bash build.sh
```

Run the host-side UI test suite:

```bash
swift test
```

The build produces:

```text
.build/armv7em-none-none-eabi/release/Presto.uf2
.build/armv7em-none-none-eabi/release/Presto.elf
```

## Wi-Fi

The current firmware includes CYW43439 Wi-Fi bring-up for Presto.

Pass your network credentials in the shell environment when you build:

```bash
WIFI_SSID="your-network" \
WIFI_PASSWORD="your-password" \
bash build.sh
```

Optional timeout override:

```bash
WIFI_SSID="your-network" \
WIFI_PASSWORD="your-password" \
WIFI_TIMEOUT_MS=20000 \
bash build.sh
```

The build script writes a temporary generated file at `Sources/Presto/WiFiConfiguration.generated.swift` and removes it again on builds where `WIFI_SSID` is not set. That file is ignored by git.

When the credentials are empty, the app stays in touch-demo mode and shows `SET WIFI CFG` on screen.

When Wi-Fi is configured, the app initializes the radio at boot and shows a touch button for Wi-Fi control. The button is disabled-looking while a join is in progress, changes to `RETRY WIFI` after failures, and changes to `RECONNECT` after a successful join. The status line is also color-coded on screen for join, success, and failure states while reporting messages such as `WIFI READY`, `WIFI JOIN`, `WIFI NO IP`, `WIFI UP`, `WIFI NO NET`, `WIFI AUTH FAIL`, or `WIFI FAIL`.

Bluetooth is not wired yet in this repo.

`HTTPRequest` and `JSONValue` are currently modeling and serialization helpers only. The app does not send HTTP requests yet.

## Flashing

Put the board into BOOTSEL mode first:

1. Hold `BOOT`
2. Tap `RESET`
3. Release `BOOT`

When the board is in BOOTSEL mode it should appear as a mounted volume such as `/Volumes/RP2350`.

To rebuild and flash in one step:

```bash
bash build.sh --flash
```

If you already built the UF2 and just want to copy it manually:

```bash
cp .build/armv7em-none-none-eabi/release/Presto.uf2 /Volumes/RP2350/
```

After the copy finishes, the board will reboot out of BOOTSEL mode and come back as a USB serial device.

## Serial Logs

Find the serial device:

```bash
ls /dev/cu.usbmodem*
```

Then open USB CDC logs from the host CLI with:

```bash
screen /dev/cu.usbmodem1101 115200
```

The current demo firmware starts on blue, changes color when you tap the background, and shows a Wi-Fi control button when credentials are configured. It logs messages such as `BOOT`, `FRAME BLUE`, `TOUCH`, `WIFI BTN`, `WIFI UP 192.168.1.42`, and `WIFI AUTH FAIL`.

To stop `screen` completely:

```text
Ctrl-A then \
```

To detach and leave it running:

```text
Ctrl-A then d
```
