import XCTest
@testable import KinescopeSDK

/// The `subtitles` of a video's metadata: a track without a description (an auto-generated one) still decodes,
/// and a track missing its link no longer drops the whole list (the menu showed only «Off»).
final class SubtitleDecodingTests: XCTestCase {

    private struct Holder: Decodable {
        let subtitles: [LossySubtitle]
    }

    func testATrackWithoutDescriptionDecodes() throws {
        let json = #"{"subtitles":[{"id":"s-1","language":"ru","url":"https://example.com/ru.vtt"}]}"#
        let tracks = try JSONDecoder().decode(Holder.self, from: Data(json.utf8)).subtitles.compactMap(\.subtitle)
        XCTAssertEqual(tracks.map(\.id), ["s-1"])
        XCTAssertEqual(tracks.first?.description, "")
    }

    func testABrokenTrackIsSkippedNotTheList() throws {
        let json = #"""
        {"subtitles":[
          {"id":"s-1","language":"ru","description":null,"url":"https://example.com/ru.vtt"},
          {"id":"s-2","language":"en","description":"Auto"},
          {"id":"s-3","language":"de","description":"","url":""}
        ]}
        """#
        let tracks = try JSONDecoder().decode(Holder.self, from: Data(json.utf8)).subtitles.compactMap(\.subtitle)
        XCTAssertEqual(tracks.map(\.id), ["s-1"])
    }
}
