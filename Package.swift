// swift-tools-version:5.7
// LottieFlexPoster — reads the poster a LottieFlex file carries (Lottie JSON or dotLottie). iOS 14+ (WebP), macOS 11+.
import PackageDescription

let package = Package(
    name: "LottieFlexPoster",
    platforms: [.iOS(.v14), .macOS(.v11)],
    products: [.library(name: "LottieFlexPoster", targets: ["LottieFlexPoster"])],
    dependencies: [.package(url: "https://github.com/airbnb/lottie-spm.git", from: "4.5.0")],
    targets: [
        .target(name: "LottieFlexPoster", dependencies: [.product(name: "Lottie", package: "lottie-spm")]),
        .testTarget(name: "LottieFlexPosterTests", dependencies: ["LottieFlexPoster"]),
    ]
)
