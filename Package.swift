// swift-tools-version:5.9
// Bu paket yalnızca çekirdek mantığı (TemizMi/Core) `swift test` ile
// sınamak içindir. Uygulamayı açmak için TemizMi.xcodeproj kullanılır.
import PackageDescription

let package = Package(
    name: "TemizMiCore",
    targets: [
        .target(name: "TemizMiCore", path: "TemizMi/Core"),
        .testTarget(name: "TemizMiCoreTests", dependencies: ["TemizMiCore"], path: "Tests/TemizMiCoreTests"),
    ]
)
