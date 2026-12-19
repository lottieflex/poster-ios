// Reads the files in Tests/fixtures, made by the LottieFlex Editor's own export code.
import XCTest
@testable import LottieFlexPoster

final class LottieFlexPosterTests: XCTestCase {
    private func fixture(_ name: String) throws -> Data {
        let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../fixtures").standardizedFileURL
        return try Data(contentsOf: dir.appendingPathComponent(name))
    }

    func testLottieJson() throws {
        let poster = try XCTUnwrap(LottieFlexPoster.read(from: fixture("with-poster.json")))
        XCTAssertEqual(poster.data, try fixture("poster.webp"))
        XCTAssertEqual(poster.mimeType, "image/webp")
        XCTAssertEqual(poster.frame, 12)
        XCTAssertEqual(poster.time, 0.4, accuracy: 1e-9)
        XCTAssertEqual([poster.width, poster.height], [1, 1])
        XCTAssertTrue(poster.lossless)
    }

    func testDotLottie() throws {
        let poster = try XCTUnwrap(LottieFlexPoster.read(from: fixture("with-poster.lottie")))
        XCTAssertEqual(poster.data, try fixture("poster.webp"))
        XCTAssertEqual(poster.frame, 12)
    }

    func testNoPoster() throws {
        XCTAssertNil(LottieFlexPoster.read(from: try fixture("no-poster.json")))
        XCTAssertNil(LottieFlexPoster.read(from: try fixture("no-poster.lottie")))
        XCTAssertNil(LottieFlexPoster.read(from: Data("not json".utf8)))
        XCTAssertNil(LottieFlexPoster.read(from: Data([1, 2, 3])))
    }

    func testManifestNamedArchive() throws {
        // Deflated entries, and the animation named by the manifest, not "main".
        let poster = try XCTUnwrap(LottieFlexPoster.read(from: fixture("manifest-named.lottie")))
        XCTAssertEqual(poster.data, try fixture("poster.webp"))
    }

    func testDamagedArchivesGiveNilNotACrash() throws {
        let file = [UInt8](try fixture("with-poster.lottie"))
        for length in stride(from: 0, to: file.count, by: 7) {
            _ = LottieFlexPoster.read(from: Data(file[0..<length]))
        }
        for i in 0..<file.count {
            var bad = file
            bad[i] ^= 0xFF
            if let poster = LottieFlexPoster.read(from: Data(bad)) {
                XCTAssertLessThanOrEqual(poster.data.count, LottieFlexPoster.maxPosterBytes)
            }
        }
    }

    func testZipBombIsRefused() throws {
        let bomb = try fixture("bomb.lottie")
        XCTAssertNil(LottieFlexPoster.read(from: bomb))
        // The same archive whose directory lies about the poster's size inflates no further than the lie.
        var bytes = [UInt8](bomb)
        let name = Array("lottieflex/poster.webp".utf8)
        var at = bytes.count - 22
        while !(bytes[at] == 0x50 && bytes[at + 1] == 0x4B && bytes[at + 2] == 0x05 && bytes[at + 3] == 0x06) { at -= 1 }
        var entry = Int(bytes[at + 16]) | Int(bytes[at + 17]) << 8 | Int(bytes[at + 18]) << 16 | Int(bytes[at + 19]) << 24
        while Array(bytes[(entry + 46)..<(entry + 46 + name.count)]) != name {
            let n = Int(bytes[entry + 28]) | Int(bytes[entry + 29]) << 8
            let e = Int(bytes[entry + 30]) | Int(bytes[entry + 31]) << 8
            let c = Int(bytes[entry + 32]) | Int(bytes[entry + 33]) << 8
            entry += 46 + n + e + c
        }
        for lie in [0, 100] {
            bytes[entry + 24] = UInt8(lie); bytes[entry + 25] = 0; bytes[entry + 26] = 0; bytes[entry + 27] = 0
            let poster = LottieFlexPoster.read(from: Data(bytes))
            XCTAssertLessThanOrEqual(poster?.data.count ?? 0, lie)
        }
    }

    func testBadInlinePoster() throws {
        func animation(_ data: String) -> Data {
            Data(#"{"metadata":{"lottieflex":{"poster":{"version":1,"data":"\#(data)"}}}}"#.utf8)
        }
        XCTAssertNil(LottieFlexPoster.read(from: animation("data:image/webp;base64,@@@not-base64@@@")))
        XCTAssertNil(LottieFlexPoster.read(from: animation("data:image/webp,plain")))
        XCTAssertNotNil(LottieFlexPoster.read(from: animation("data:image/webp;base64,AAAA")))
    }
}
