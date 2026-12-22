// swift-tools-version:5.9

import PackageDescription

let package = Package(
    name: "JDUIUpdates",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "JDUIUpdates", targets: ["JDUIUpdates"])
    ],
    dependencies: [
        .package(url: "https://github.com/johannesd/BlocksKit.git", from: "2.2.7"),
        .package(url: "https://github.com/johannesd/JDBindings.git", from: "0.1.2")
    ],
    targets: [
        .target(
            name: "JDUIUpdates",
            dependencies: [
                .product(name: "BlocksKit", package: "BlocksKit"),
                .product(name: "JDBindings", package: "JDBindings")
            ],
            path: ".",
            exclude: ["JDUIUpdates.podspec"],
            publicHeadersPath: "include",
            cSettings: [.headerSearchPath("include/JDUIUpdates")]
        )
    ]
)
