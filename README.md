<div align="center">

# LottieFlexPoster for iOS

**A still image inside your Lottie file — shown while the animation loads, kept if it fails.**

[Website](https://lottieflex.com/) · [Install](#install) · [Usage](#usage) · [API](#api) · [File format](#file-format) · [Web](https://www.npmjs.com/package/@lottieflex/poster)

</div>

---

> **LottieFlex is launching soon.** The website and the editor open at launch; this library already works today.
>
> **[Get early access →](https://lottieflex.com/)** Leave your email and we'll send you an invitation.

A Lottie animation shows nothing until it has loaded — an empty box, and for good if the file cannot play. A
**LottieFlex poster** is one frame of the animation, saved as a WebP image **inside the file itself**.
`LottieFlexPoster` shows it while [lottie-ios](https://github.com/airbnb/lottie-ios) loads the animation and keeps it
if loading fails.

- **One file.** The poster travels inside the Lottie JSON or dotLottie file. Nothing extra to bundle or keep in sync.
- **A drop-in view.** `LottieFlexView` is lottie-ios's `LottieView` with the poster as its placeholder.
- **Plays everywhere as before.** Every Lottie player ignores the poster; files without one are left untouched.
- **Safe with any file.** A damaged or hostile file gives `nil`, never a crash; archives are read with every offset
  checked and sizes capped.

Made by [LottieFlex](https://lottieflex.com/), the editor that writes these files. The poster is set there with
**Set as Poster** in the Timeline and saved with **Poster / Fallback** when you export Lottie (JSON or dotLottie).

## Requirements

- iOS 14+ or macOS 11+
- Swift 5.7+ (Xcode 14+)
- lottie-ios 4.5+, installed with this package through [`lottie-spm`](https://github.com/airbnb/lottie-spm)

## Install

In Xcode choose **File › Add Package Dependencies…**, enter

```
https://github.com/lottieflex/poster-ios
```

and add the **LottieFlexPoster** product to your app target. Or, in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/lottieflex/poster-ios", from: "0.1.0"),
],
targets: [
    .target(name: "MyApp", dependencies: [
        .product(name: "LottieFlexPoster", package: "poster-ios"),
    ]),
]
```

## Usage

### Show an animation with its poster

Use `LottieFlexView` where you would use `LottieView`:

```swift
import SwiftUI
import LottieFlexPoster

struct HeroView: View {
    var body: some View {
        LottieFlexView("hero")   // hero.lottie or hero.json in the app bundle
            .looping()
            .resizable()
            .frame(width: 240, height: 240)
    }
}
```

The poster shows while the animation loads and stays if it cannot load. Every `LottieView` modifier (`.looping()`,
`.resizable()`, `.playing()`, …) works on it. A file without a poster shows nothing extra. Pass `bundle:` for an
animation in another bundle.

### Read the poster yourself

```swift
import LottieFlexPoster

if let poster = LottieFlexPoster.named("hero") {   // hero.json or hero.lottie in the main bundle
    imageView.image = poster.image                  // UIImage
}

let poster = LottieFlexPoster.read(from: data)      // a file's bytes, for example downloaded
```

Show it in SwiftUI with `LottieFlexPosterImage(poster)`, which fits the image to its frame.

## API

| | |
|---|---|
| `LottieFlexView(_ name:bundle:)` | `LottieView` for the animation `name` (`.lottie` or `.json`), with its poster as the placeholder |
| `LottieFlexPoster.named(_:bundle:)` | The poster of a bundled animation, or `nil` |
| `LottieFlexPoster.read(from:)` | The poster in a Lottie JSON or dotLottie file's `Data`, or `nil` |
| `LottieFlexPoster.from(animation:)` | The poster in an already-parsed Lottie JSON animation, or `nil` |
| `LottieFlexPosterImage(_:)` | The poster as a SwiftUI view, fitted to its frame (empty for `nil`) |

`LottieFlexPoster` holds:

| Property | Type | Meaning |
|---|---|---|
| `data` | `Data` | The poster image file (WebP) |
| `image` | `UIImage?` | The decoded image (iOS) |
| `mimeType` | `String` | `image/webp` |
| `width`, `height` | `Int` | Its size in pixels |
| `frame` | `Double` | The frame it shows, at the file's frame rate |
| `time` | `Double` | The same moment in seconds from the start |
| `lossless` | `Bool` | Whether the WebP is lossless |

Limits: `LottieFlexPoster.maxPosterBytes` (16 MB) for the image and `LottieFlexPoster.maxAnimationBytes` (128 MB) for
the animation entry of an archive.

## File format

| File | Where the image is |
|---|---|
| Lottie JSON | `metadata.lottieflex.poster.data` — a `data:image/webp;base64,…` URL |
| dotLottie | The archive entry `lottieflex/poster.webp`, named by `metadata.lottieflex.poster.path` |

`metadata.lottieflex.poster` also holds `version` (1), `frame`, `time`, `width`, `height` and `lossless`. The full
description is in the [web library's README](https://www.npmjs.com/package/@lottieflex/poster#file-format).

## Other platforms

- **Web:** [`@lottieflex/poster`](https://www.npmjs.com/package/@lottieflex/poster) on npm, for lottie-web and the
  dotLottie player.
- **Android:** `com.lottieflex:poster`, for lottie-compose.

## License

MIT © [LottieFlex](https://lottieflex.com/)

The LottieFlex and NeoLottie names and logos belong to LottieFlex. The MIT License covers the code only, not the names or logos.
