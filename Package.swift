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
            sources: ["host/stub.c"],
            publicHeadersPath: "include"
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
        .testTarget(
            name: "UITests",
            dependencies: ["Firmware", "PrestoUI"],
            path: "Tests/UITests"
        ),
    ],
    cxxLanguageStandard: .cxx17
)
