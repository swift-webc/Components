// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "ComponentsTests",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(
            name: "t_components",
            targets: [
                "ComponentsTestFlows",
            ]
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/swift-dsl/HTML.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-dsl/CSS.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-dsl/JS.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-webc/Constructors.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-lco/Assets.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-tooling/TestFlows.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-dsl/DSL.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-lco/References.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-lco/Research.git",
            branch: "master"
        ),
        .package(
            path: ".."
        ),
    ],
    targets: [
        .executableTarget(
            name: "ComponentsTestFlows",
            dependencies: [
                .product(
                    name: "MarkupComponents",
                    package: "Components"
                ),
                .product(
                    name: "WebComponents",
                    package: "Components"
                ),
                .product(
                    name: "HTML",
                    package: "HTML"
                ),
                .product(
                    name: "CSS",
                    package: "CSS"
                ),
                .product(
                    name: "JS",
                    package: "JS"
                ),
                .product(
                    name: "Constructors",
                    package: "Constructors"
                ),
                .product(
                    name: "Assets",
                    package: "Assets"
                ),
                .product(
                    name: "TestFlows",
                    package: "TestFlows"
                ),
                .product(
                    name: "DSL",
                    package: "DSL"
                ),
                .product(
                    name: "Provenance",
                    package: "DSL"
                ),
                .product(
                    name: "SiteMacros",
                    package: "Components"
                ),
                .product(
                    name: "References",
                    package: "References"
                ),
                .product(
                    name: "Research",
                    package: "Research"
                ),
            ]
        ),
    ],
    swiftLanguageModes: [
        .v6,
    ]
)
