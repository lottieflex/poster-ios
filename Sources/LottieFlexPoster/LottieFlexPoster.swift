// LottieFlexPoster — the poster a LottieFlex file carries: one still image of the animation (WebP), kept in the file.
//
//   Lottie JSON — metadata.lottieflex.poster.data, a "data:image/webp;base64,…" URL
//   dotLottie   — the archive entry "lottieflex/poster.webp", named by metadata.lottieflex.poster.path
//
// A file without a poster, or whose poster was dropped by a tool that re-wrote it, gives nil; so does a damaged one.
//
// LottieFlex — https://lottieflex.com/ · MIT License
// No dependencies: the dotLottie archive is read here (stored entries; deflated ones with Apple's Compression).
import Foundation
#if canImport(Compression)
import Compression
#endif
#if canImport(UIKit)
import UIKit
#endif

public struct LottieFlexPoster {
    /// The image file (WebP).
    public let data: Data
    public let mimeType: String
    /// The poster's frame, in the file's frame rate, and the same moment in seconds.
    public let frame: Double
    public let time: Double
    public let width: Int
    public let height: Int
    public let lossless: Bool

    public static let version = 1
    public static let archivePath = "lottieflex/poster.webp"

    /// The poster in a Lottie JSON or dotLottie file's bytes, or nil.
    public static func read(from file: Data) -> LottieFlexPoster? {
        if file.count > 4, file.starts(with: [0x50, 0x4B, 0x03, 0x04]) { return fromArchive(file) }
        guard let animation = try? JSONSerialization.jsonObject(with: file) else { return nil }
        return from(animation: animation)
    }

    /// The poster of the animation named `name` in `bundle` (`name.json` or `name.lottie`), or nil.
    public static func named(_ name: String, bundle: Bundle = .main) -> LottieFlexPoster? {
        for ext in ["json", "lottie"] {
            if let url = bundle.url(forResource: name, withExtension: ext), let file = try? Data(contentsOf: url) {
                return read(from: file)
            }
        }
        return nil
    }

    #if canImport(UIKit)
    /// The poster as an image (iOS 14+ decodes WebP).
    public var image: UIImage? { UIImage(data: data) }
    #endif

    // MARK: - Lottie JSON

    private static func metadata(_ animation: Any) -> [String: Any]? {
        guard let root = animation as? [String: Any],
              let meta = root["metadata"] as? [String: Any],
              let lottieflex = meta["lottieflex"] as? [String: Any],
              let poster = lottieflex["poster"] as? [String: Any],
              (poster["version"] as? NSNumber)?.intValue == version else { return nil }
        return poster
    }

    private static func make(_ meta: [String: Any], data: Data) -> LottieFlexPoster {
        LottieFlexPoster(
            data: data,
            mimeType: meta["mimeType"] as? String ?? "image/webp",
            frame: (meta["frame"] as? NSNumber)?.doubleValue ?? 0,
            time: (meta["time"] as? NSNumber)?.doubleValue ?? 0,
            width: (meta["width"] as? NSNumber)?.intValue ?? 0,
            height: (meta["height"] as? NSNumber)?.intValue ?? 0,
            lossless: (meta["lossless"] as? Bool) ?? false
        )
    }

    /// The poster in an already-parsed Lottie JSON animation, or nil.
    public static func from(animation: Any) -> LottieFlexPoster? {
        guard let meta = metadata(animation), let url = meta["data"] as? String,
              url.utf8.count <= maxPosterBytes / 3 * 4 + 256, url.hasPrefix("data:"), let comma = url.firstIndex(of: ","),
              url[..<comma].hasSuffix(";base64"),
              let data = Data(base64Encoded: String(url[url.index(after: comma)...])) else { return nil }
        return make(meta, data: data)
    }

    // MARK: - dotLottie (a ZIP archive)
    //
    // A damaged or hostile archive gives nil, never a crash or a flooded memory: every offset is checked against the
    // file's length before it is read, and an entry that inflates past its limit is refused (a "ZIP bomb").

    /// The most an animation entry may inflate to (a Lottie JSON with its images inside stays far below it).
    public static let maxAnimationBytes = 128 * 1024 * 1024
    /// The most the poster image may inflate to (the Editor's are tens of kilobytes).
    public static let maxPosterBytes = 16 * 1024 * 1024
    /// The most entries an archive may list before it is refused as hostile (a dotLottie holds a handful).
    static let maxEntries = 4096

    private struct ZipEntry {
        let name: String
        let method: Int
        let compressed: Int
        let size: Int
        let local: Int
    }

    private static func fromArchive(_ file: Data) -> LottieFlexPoster? {
        let bytes = [UInt8](file)
        guard let entries = zipDirectory(bytes),
              let main = animationEntry(bytes, entries),
              let json = zipData(bytes, main, limit: maxAnimationBytes),
              let animation = try? JSONSerialization.jsonObject(with: json),
              let meta = metadata(animation) else { return nil }
        let path = meta["path"] as? String ?? archivePath
        guard let entry = entries.first(where: { $0.name == path }),
              let data = zipData(bytes, entry, limit: maxPosterBytes), !data.isEmpty else { return nil }
        return make(meta, data: data)
    }

    private static func u16(_ bytes: [UInt8], _ i: Int) -> Int? {
        guard i >= 0, i + 2 <= bytes.count else { return nil }
        return Int(bytes[i]) | Int(bytes[i + 1]) << 8
    }

    private static func u32(_ bytes: [UInt8], _ i: Int) -> Int? {
        guard let low = u16(bytes, i), let high = u16(bytes, i + 2) else { return nil }
        return low | high << 16
    }

    /// The archive's directory: every entry's name and where its data is, or nil when it is not a readable ZIP.
    private static func zipDirectory(_ bytes: [UInt8]) -> [ZipEntry]? {
        guard bytes.count >= 22 else { return nil }
        var end = -1
        var i = bytes.count - 22
        while i >= max(0, bytes.count - 22 - 0xFFFF) {
            if u32(bytes, i) == 0x06054B50 { end = i; break }
            i -= 1
        }
        guard end >= 0, let count = u16(bytes, end + 10), count <= maxEntries,
              var at = u32(bytes, end + 16) else { return nil }
        var entries: [ZipEntry] = []
        for _ in 0..<count {
            guard u32(bytes, at) == 0x02014B50,
                  let method = u16(bytes, at + 10), let compressed = u32(bytes, at + 20), let size = u32(bytes, at + 24),
                  let nameLength = u16(bytes, at + 28), let extra = u16(bytes, at + 30), let comment = u16(bytes, at + 32),
                  let local = u32(bytes, at + 42), at + 46 + nameLength <= bytes.count else { return nil }
            let name = String(decoding: bytes[(at + 46)..<(at + 46 + nameLength)], as: UTF8.self)
            entries.append(ZipEntry(name: name, method: method, compressed: compressed, size: size, local: local))
            at += 46 + nameLength + extra + comment
        }
        return entries
    }

    /// One entry's data, at most `limit` bytes once inflated, or nil. Stored (0) and deflated (8) entries are read.
    private static func zipData(_ bytes: [UInt8], _ entry: ZipEntry, limit: Int) -> Data? {
        guard entry.size <= limit, u32(bytes, entry.local) == 0x04034B50,
              let nameLength = u16(bytes, entry.local + 26), let extra = u16(bytes, entry.local + 28) else { return nil }
        let start = entry.local + 30 + nameLength + extra
        guard start + entry.compressed <= bytes.count else { return nil }
        let data = Data(bytes[start..<(start + entry.compressed)])
        if entry.method == 0 { return data.count <= limit ? data : nil }
        if entry.method == 8 { return inflate(data, size: entry.size) }
        return nil
    }

    /// The archive's animation: the one its manifest names first (`animations/<id>.json`), else `animations/main.json`
    /// (what the Editor writes), else the first animation in it — so a file another tool re-packed still reads.
    private static func animationEntry(_ bytes: [UInt8], _ entries: [ZipEntry]) -> ZipEntry? {
        func named(_ name: String) -> ZipEntry? { entries.first { $0.name == name } }
        if let manifest = named("manifest.json"),
           let data = zipData(bytes, manifest, limit: 1024 * 1024),
           let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let first = (root["animations"] as? [[String: Any]])?.first?["id"] as? String,
           let entry = named("animations/\(first).json") {
            return entry
        }
        return named("animations/main.json") ?? entries.first {
            $0.name.hasPrefix("animations/") && $0.name.hasSuffix(".json") && !$0.name.dropFirst(11).contains("/")
        }
    }

    /// Inflates raw DEFLATE into exactly `size` bytes (the size the archive declares, already within its limit).
    private static func inflate(_ data: Data, size: Int) -> Data? {
        #if canImport(Compression)
        guard size > 0, !data.isEmpty else { return size == 0 ? Data() : nil }
        // Compression's ZLIB algorithm reads raw DEFLATE, which is what ZIP stores. It writes at most `size` bytes,
        // whatever the data would inflate to.
        var output = Data(count: size)
        let written = output.withUnsafeMutableBytes { out in
            data.withUnsafeBytes { input in
                compression_decode_buffer(
                    out.bindMemory(to: UInt8.self).baseAddress!, size,
                    input.bindMemory(to: UInt8.self).baseAddress!, data.count, nil, COMPRESSION_ZLIB)
            }
        }
        return written == size ? output : nil
        #else
        return nil
        #endif
    }
}
