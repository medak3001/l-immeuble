// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "MoteurImmeuble",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "MoteurImmeuble", targets: ["MoteurImmeuble"])],
    targets: [
        .target(name: "MoteurImmeuble"),
        .testTarget(name: "MoteurImmeubleTests", dependencies: ["MoteurImmeuble"], resources: [.copy("Fixtures")]),
    ])
