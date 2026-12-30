// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "rep_queue_native",
  platforms: [.iOS("15.0")],
  products: [
    .library(name: "rep-queue-native", targets: ["rep_queue_native"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "rep_queue_native",
      dependencies: [.product(name: "FlutterFramework", package: "FlutterFramework")]
    )
  ]
)
