// swift-tools-version: 5.9

// Follow The Tune – en iPad-app som lär barn spela piano via MIDI.
//
// I Swift Playgrounds (iPad/Mac) och Xcode byggs hela appen.
// På Linux/CLI (`swift test`) byggs bara den plattformsoberoende kärnan
// i Sources/App/Core så att logiken kan testas utan Apples ramverk.

import PackageDescription

#if canImport(AppleProductTypes)
import AppleProductTypes

let package = Package(
    name: "Follow The Tune",
    defaultLocalization: "sv",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "Follow The Tune",
            targets: ["AppModule"],
            bundleIdentifier: "unotilly.PianoFlow",
            displayVersion: "2.0.0",
            bundleVersion: "20261128",
            appIcon: .asset("AppIcon"),
            accentColor: .asset("AccentColor"),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .landscapeRight,
                .landscapeLeft,
                .portrait,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ],
            capabilities: [
                .bluetoothAlways(purposeString: "Follow The Tune använder Bluetooth för att ansluta till ditt MIDI-piano."),
                .microphone(purposeString: "Follow The Tune lyssnar med mikrofonen på ditt piano för att höra vilka toner du spelar. Ljudet sparas eller skickas aldrig.")
            ],
            appCategory: .education,
            // Samma Info.plist som Xcode-projektet: tillåter http för länkar till låtar, och sätter startskärmen.
            additionalInfoPlistContentFilePath: "Info.plist"
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "Sources/App"
        )
    ]
)

#else

let package = Package(
    name: "Follow The Tune",
    products: [
        .library(name: "PianoCore", targets: ["PianoCore"])
    ],
    targets: [
        .target(
            name: "PianoCore",
            path: "Sources/App/Core"
        ),
        .testTarget(
            name: "PianoCoreTests",
            dependencies: ["PianoCore"],
            path: "Tests/PianoCoreTests"
        )
    ]
)

#endif
