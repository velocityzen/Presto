#!/usr/bin/env /bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

PRODUCT_NAME="Presto"
SWIFTPM_TRIPLE="armv7em-none-none-eabi"
SWIFT_BUILD_TYPE="release"
BUILD_TYPE="RelWithDebInfo"

SDK_VERSION="2.2.0"
TOOLCHAIN_VERSION="14_2_Rel1"
CMAKE_VERSION="3.31.5"
NINJA_VERSION="1.12.1"
PICOTOOL_VERSION="2.2.0-a4"

BOARD="pimoroni_pico_plus2_w_rp2350"
IMPORTED_LIBS="pico_stdlib,hardware_adc,hardware_base,hardware_boot_lock,hardware_claim,hardware_clocks,hardware_divider,hardware_dma,hardware_exception,hardware_flash,hardware_gpio,hardware_i2c,hardware_interp,hardware_irq,hardware_pio,hardware_pll,hardware_powman,hardware_pwm,hardware_rcp,hardware_resets,hardware_sha256,hardware_spi,hardware_sync,hardware_sync_spin_lock,hardware_ticks,hardware_timer,hardware_uart,hardware_vreg,hardware_watchdog,hardware_xip_cache,hardware_xosc,pico_aon_timer,pico_flash,pico_i2c_slave,pico_multicore,pico_rand,pico_sha256,pico_status_led,pico_stdio,pico_stdio_rtt,pico_stdio_uart,pico_stdlib_headers,pico_sync,pico_time,pico_unique_id,pico_util,pico_stdio_usb"
IMPORTED_LIBS_MORE="pico_cyw43_arch,pico_cyw43_arch_lwip_poll,pico_lwip,pico_lwip_arch,pico_lwip_http"

SWIFT_PACKAGE_RUNNER=()
SWIFT_TOOLCHAIN_BIN=""
MODULE_CACHE_PATH="${TMPDIR:-/tmp}/presto-swift-module-cache"
TOOLSET_PATH="$SCRIPT_DIR/.build/toolset.json"
CMAKE_HARNESS_PATH="$SCRIPT_DIR/Firmware/BuildSupport/CMakeHarness"
WIFI_CONFIG_PATH="$SCRIPT_DIR/Sources/Presto/WiFiConfiguration.generated.swift"
SWIFTPM_HOME="$SCRIPT_DIR/.build/swiftpm-home"
SWIFTPM_CACHE="$SWIFTPM_HOME/.cache"

resolve_swift_runner() {
  if [ -f "$SCRIPT_DIR/.swift-version" ]; then
    export SWIFT_VERSION="$(tr -d '[:space:]' < "$SCRIPT_DIR/.swift-version")"
  fi

  if [ -f "$HOME/.swiftly/config.json" ] && [ -d "$HOME/Library/Developer/Toolchains" ]; then
    local swiftly_inuse=""
    swiftly_inuse="$(sed -n 's/.*"inUse" : "\(.*\)".*/\1/p' "$HOME/.swiftly/config.json" | head -n 1)"
    if [ -n "${swiftly_inuse:-}" ]; then
      local toolchain_dir=""
      toolchain_dir="$(find "$HOME/Library/Developer/Toolchains" -maxdepth 1 -type d -name "swift-${swiftly_inuse}*" | sort | head -n 1)"
      if [ -n "${toolchain_dir:-}" ] && [ -x "$toolchain_dir/usr/bin/swift" ]; then
        SWIFT_TOOLCHAIN_BIN="$toolchain_dir/usr/bin"
        export PATH="$SWIFT_TOOLCHAIN_BIN:$PATH"
        SWIFT_PACKAGE_RUNNER=("$SWIFT_TOOLCHAIN_BIN/swift")
      fi
    fi
  fi

  if [ "${#SWIFT_PACKAGE_RUNNER[@]}" -eq 0 ] && command -v swift >/dev/null 2>&1; then
    SWIFT_PACKAGE_RUNNER=("swift")
  fi

  if [ "${#SWIFT_PACKAGE_RUNNER[@]}" -eq 0 ]; then
    echo "Neither swiftly nor swift was found in PATH."
    exit 1
  fi
}

resolve_bundle_path() {
  local default_bundle_path="$SCRIPT_DIR/.build/pico-sdk-bundle"

  if [ -z "${PICO_SDK_BUNDLE_PATH:-}" ]; then
    local candidate=""
    for candidate in \
      "$default_bundle_path" \
      "$SCRIPT_DIR/.build/plugins/PrepareEnvironmentPlugin/outputs/pico-sdk-bundle"
    do
      if [ -d "$candidate" ]; then
        export PICO_SDK_BUNDLE_PATH="$candidate"
        break
      fi
    done
  fi

  if [ -z "${PICO_SDK_BUNDLE_PATH:-}" ] || [ ! -d "$PICO_SDK_BUNDLE_PATH" ]; then
    bootstrap_bundle "$default_bundle_path"
    export PICO_SDK_BUNDLE_PATH="$default_bundle_path"
  fi

  export PICO_SDK_PATH="${PICO_SDK_BUNDLE_PATH}/sdk/${SDK_VERSION}"
  export PICO_TOOLCHAIN_PATH="${PICO_SDK_BUNDLE_PATH}/toolchain/${TOOLCHAIN_VERSION}"
  export SDK_PATH="${PICO_TOOLCHAIN_PATH}/arm-none-eabi"
  export LD_PATH="${PICO_TOOLCHAIN_PATH}/bin/arm-none-eabi-ld"
  export PICOTOOL_PATH="${PICO_SDK_BUNDLE_PATH}/picotool/${PICOTOOL_VERSION}/picotool/picotool"
  export CMAKE_DIR="${PICO_SDK_BUNDLE_PATH}/cmake/v${CMAKE_VERSION}/bin"
  export CMAKE_BIN="${CMAKE_DIR}/cmake"
  export NINJA_DIR="${PICO_SDK_BUNDLE_PATH}/ninja/v${NINJA_VERSION}"
  export NINJA_BIN="${NINJA_DIR}/ninja"
}

bootstrap_bundle() {
  local bundle_root="$1"
  local bootstrap_root="$SCRIPT_DIR/.build/bootstrap"
  local downloader_dir="$bootstrap_root/PicoSDKDownloader"

  echo "Pico SDK bundle not found. Bootstrapping dependencies into:"
  echo "  $bundle_root"

  mkdir -p "$bootstrap_root"

  if [ ! -d "$downloader_dir/.git" ]; then
    rm -rf "$downloader_dir"
    git clone --depth 1 https://github.com/sympatito/PicoSDKDownloader "$downloader_dir"
  fi

  "${SWIFT_PACKAGE_RUNNER[@]}" run \
    --package-path "$downloader_dir" \
    pico-bootstrap install \
    --sdk "$SDK_VERSION" \
    --toolchain "$TOOLCHAIN_VERSION" \
    --cmake "$CMAKE_VERSION" \
    --ninja "$NINJA_VERSION" \
    --picotool "$PICOTOOL_VERSION" \
    --openocd "0.12.0+dev" \
    --root "$bundle_root" \
    --include-sdk-tools false
}

write_toolset() {
  mkdir -p "$SCRIPT_DIR/.build"

  cat >"$TOOLSET_PATH" <<EOF
{
    "schemaVersion": "1.0",
    "swiftCompiler": {
        "extraCLIOptions": [
            "-Xfrontend", "-disable-stack-protector",
            "-enable-experimental-feature", "Embedded",
            "-sdk", "${SDK_PATH}", "-wmo"
        ]
    },
    "cCompiler": {
        "extraCLIOptions": [
            "--sysroot", "${SDK_PATH}"
        ]
    },
    "linker": {
        "path": "${LD_PATH}",
        "extraCLIOptions": [
            "-static", "-L${SDK_PATH}/lib"
        ]
    }
}
EOF
}

collect_include_flags() {
  local sdk_include_flags=""
  local cxx_include_flags=""

  mkdir -p "$MODULE_CACHE_PATH"

  while IFS= read -r include_dir; do
    sdk_include_flags+=" -Xcc -I${include_dir}"
  done < <(
    {
      printf '%s\n' "$PICO_SDK_PATH/src/boards/include"
      find "$PICO_SDK_PATH/src/common" -type d -name include | sort
      find "$PICO_SDK_PATH/src/rp2350" -type d -name include | sort
      find "$PICO_SDK_PATH/src/rp2_common" -type d -name include | sort
      printf '%s\n' "$PICO_SDK_PATH/lib/cyw43-driver/src"
      printf '%s\n' "$PICO_SDK_PATH/lib/lwip/src/include"
      printf '%s\n' "$PICO_SDK_PATH/lib/tinyusb/src"
    } | awk '!seen[$0]++'
  )

  if [ -d "$SDK_PATH/include/c++" ]; then
    local cxx_include_root=""
    cxx_include_root="$(find "$SDK_PATH/include/c++" -mindepth 1 -maxdepth 1 -type d | sort | tail -n 1)"
    if [ -n "${cxx_include_root:-}" ]; then
      cxx_include_flags+=" -Xcc -I${cxx_include_root}"
      cxx_include_flags+=" -Xcc -I${cxx_include_root}/arm-none-eabi"
      cxx_include_flags+=" -Xcc -I${cxx_include_root}/backward"
    fi
  fi

  EXTRA_CONFIG_PARAMS="-Xswiftc -g -Xswiftc -debug-info-format=dwarf -Xcc -g"
  EXTRA_CONFIG_PARAMS+=" -Xswiftc -module-cache-path -Xswiftc ${MODULE_CACHE_PATH}"
  EXTRA_CONFIG_PARAMS+=" -Xswiftc -enable-experimental-feature -Xswiftc SymbolLinkageMarkers"
  EXTRA_CONFIG_PARAMS+=" -Xcc -fmodules-cache-path=${MODULE_CACHE_PATH}"
  EXTRA_CONFIG_PARAMS+="${sdk_include_flags}"
  EXTRA_CONFIG_PARAMS+="${cxx_include_flags}"
  export EXTRA_CONFIG_PARAMS
}

swift_string_literal() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//\"/\\\"}"
  value="${value//$'\n'/\\n}"
  value="${value//$'\r'/\\r}"
  value="${value//$'\t'/\\t}"
  printf '%s' "$value"
}

write_wifi_config() {
  local ssid="${WIFI_SSID:-}"
  local password="${WIFI_PASSWORD:-}"
  local timeout="${WIFI_TIMEOUT_MS:-15000}"

  if [ -z "$ssid" ]; then
    rm -f "$WIFI_CONFIG_PATH"
    return
  fi

  if ! [[ "$timeout" =~ ^[0-9]+$ ]]; then
    echo "WIFI_TIMEOUT_MS must be an unsigned integer."
    exit 1
  fi

  local escaped_ssid=""
  local escaped_password=""
  escaped_ssid="$(swift_string_literal "$ssid")"
  escaped_password="$(swift_string_literal "$password")"

  cat >"$WIFI_CONFIG_PATH" <<EOF
enum BuildWiFiConfiguration {
    static let ssid = "${escaped_ssid}"
    static let password = "${escaped_password}"
    static let connectionTimeoutMilliseconds: UInt32 = ${timeout}
}
EOF

  EXTRA_CONFIG_PARAMS+=" -Xswiftc -D -Xswiftc PRESTO_WIFI_FROM_ENV"
  export EXTRA_CONFIG_PARAMS
}

resolve_stdio() {
  STDIO_UART=0
  STDIO_USB=1
  STDIO_RTT=0

  if [[ "${1:-}" == "--cortex-debug" ]]; then
    STDIO_UART=1
    STDIO_USB=0
  elif [[ "${1:-}" == "--rtt" ]]; then
    STDIO_USB=0
    STDIO_RTT=1
  fi

  export STDIO_UART STDIO_USB STDIO_RTT
}

build_swift_product() {
  mkdir -p "$SWIFTPM_CACHE"

  env HOME="$SWIFTPM_HOME" XDG_CACHE_HOME="$SWIFTPM_CACHE" \
    "${SWIFT_PACKAGE_RUNNER[@]}" build -v \
    --build-system native \
    --configuration "$SWIFT_BUILD_TYPE" \
    --disable-sandbox \
    --toolset "$TOOLSET_PATH" \
    --triple "$SWIFTPM_TRIPLE" \
    $EXTRA_CONFIG_PARAMS
}

finalize_binary() {
  local output_dir="$SCRIPT_DIR/.build/${SWIFTPM_TRIPLE}/${SWIFT_BUILD_TYPE}"
  local build_artifact="$output_dir/lib${PRODUCT_NAME}.a"
  local cmake_build_dir="$SCRIPT_DIR/.build/cmake/${BOARD}"
  local imported_libs="${IMPORTED_LIBS},${IMPORTED_LIBS_MORE}"
  local cmake_path_env="$CMAKE_DIR:$NINJA_DIR:${PATH}"

  if [ ! -f "$build_artifact" ]; then
    echo "Expected Swift build artifact not found: $build_artifact"
    exit 1
  fi

  mkdir -p "$cmake_build_dir"

  env PATH="$cmake_path_env" \
    "$CMAKE_BIN" \
    -S "$CMAKE_HARNESS_PATH" \
    -B "$cmake_build_dir" \
    -G Ninja \
    -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
    -DPICO_SDK_PATH="$PICO_SDK_PATH" \
    -DPICOTOOL_PATH="$PICOTOOL_PATH" \
    -DBOARD_TYPE="$BOARD" \
    -DPROJECT_NAME="$PRODUCT_NAME" \
    -DTOOLCHAIN_VERSION="$TOOLCHAIN_VERSION" \
    -DSDK_VERSION="$SDK_VERSION" \
    -DIMPORTED_LIBS="$imported_libs" \
    -DIMPORTED_LOCATION="$build_artifact" \
    -DSTDIO_UART="$STDIO_UART" \
    -DSTDIO_USB="$STDIO_USB" \
    -DSTDIO_RTT="$STDIO_RTT"

  env PATH="$cmake_path_env" "$CMAKE_BIN" --build "$cmake_build_dir"

  cp "$cmake_build_dir/${PRODUCT_NAME}.elf" "$output_dir/${PRODUCT_NAME}.elf"
  cp "$cmake_build_dir/${PRODUCT_NAME}.uf2" "$output_dir/${PRODUCT_NAME}.uf2"
}

flash_if_needed() {
  if [[ "${1:-}" != "--flash" ]]; then
    return
  fi

  while true; do
    if "$PICOTOOL_PATH" info >/dev/null 2>&1; then
      echo "Device found."
      break
    fi

    echo "Waiting for device in BOOTSEL mode. Hold BOOT, tap RESET, then try again in 2 seconds."
    sleep 2
  done

  "$PICOTOOL_PATH" load "$SCRIPT_DIR/.build/${SWIFTPM_TRIPLE}/${SWIFT_BUILD_TYPE}/${PRODUCT_NAME}.uf2"
  "$PICOTOOL_PATH" reboot
}

resolve_swift_runner
resolve_bundle_path
write_toolset
collect_include_flags
write_wifi_config
resolve_stdio "${1:-}"
build_swift_product
finalize_binary
flash_if_needed "${1:-}"
