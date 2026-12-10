// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "GlossaApp",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "GlossaApp", targets: ["GlossaApp"])],
    dependencies: [
        .package(path: "../GlossaCapture"),
        .package(path: "../GlossaTranslation"),
        .package(path: "../GlossaIntegration")
    ],
    targets: [
        .executableTarget(name: "GlossaApp", dependencies: [
            .product(name: "GlossaCapture", package: "GlossaCapture"),
            .product(name: "GlossaTranslation", package: "GlossaTranslation"),
            .product(name: "GlossaIntegration", package: "GlossaIntegration")
        ])
    ]
)
