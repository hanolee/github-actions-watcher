// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GitHubActionWatcher",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "GitHubActionWatcher",
            path: "GitHubActionWatcher",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
