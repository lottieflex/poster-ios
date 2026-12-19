// LottieFlexView — lottie-ios's LottieView, with the file's poster shown automatically while the animation loads and
// when it cannot load. Use it wherever you would use LottieView for a bundled animation; every LottieView modifier
// (.looping(), .resizable(), .playing(), …) works on it. A file without a poster shows nothing extra.
//
// LottieFlex — https://lottieflex.com/ · MIT License
//
//   LottieFlexView("animation")
//     .looping()
//     .resizable()
#if canImport(SwiftUI)
import SwiftUI
import Lottie

/// The poster as a SwiftUI view, fitted to its frame (empty when the file has none).
public struct LottieFlexPosterImage: View {
    private let poster: LottieFlexPoster?

    public init(_ poster: LottieFlexPoster?) { self.poster = poster }

    public var body: some View {
        #if canImport(UIKit)
        if let data = poster?.data, let image = UIImage(data: data) {
            Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
        }
        #elseif canImport(AppKit)
        if let data = poster?.data, let image = NSImage(data: data) {
            Image(nsImage: image).resizable().aspectRatio(contentMode: .fit)
        }
        #endif
    }
}

/// The animation `name` (`name.lottie` or `name.json`) in `bundle`, with its poster until it plays.
@MainActor
public func LottieFlexView(_ name: String, bundle: Bundle = .main) -> LottieView<LottieFlexPosterImage> {
    let poster = LottieFlexPoster.named(name, bundle: bundle)
    return LottieView {
        if bundle.url(forResource: name, withExtension: "lottie") != nil {
            return LottieAnimationSource.dotLottieFile(try await DotLottieFile.named(name, bundle: bundle))
        }
        return LottieAnimation.named(name, bundle: bundle).map(LottieAnimationSource.lottieAnimation)
    } placeholder: {
        LottieFlexPosterImage(poster)
    }
}
#endif
