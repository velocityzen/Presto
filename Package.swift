// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Presto",
    products: [
        .library(
            name: "Presto",
            type: .static,
            targets: ["Presto"]
        )
    ],
    targets: [
        .target(
            name: "FirmwareBSP",
            path: "Firmware/BSP",
            publicHeadersPath: "include",
            cxxSettings: [
                .define("PICO_CONFIG_HEADER", to: "presto_pico_config.h"),
                .headerSearchPath("../BuildSupport/CMakeHarness"),
            ]
        ),
        .target(
            name: "Firmware",
            dependencies: ["FirmwareBSP"],
            path: "Firmware",
            exclude: [
                "BSP",
                "BuildSupport",
            ],
            sources: [
                "Color.swift",
                "DebugConsole.swift",
                "FrameBuffer.swift",
                "PrestoBoard.swift",
                "TouchPoint.swift",
                "WiFi.swift",
            ]
        ),
        .target(
            name: "PrestoUI",
            dependencies: ["Firmware"],
            path: "Sources/UI",
            exclude: ["UI.md"]
        ),
        .target(
            name: "Presto",
            dependencies: ["Firmware", "PrestoUI"],
            path: "Sources/Presto"
        ),
    ],
    cxxLanguageStandard: .cxx17
)
