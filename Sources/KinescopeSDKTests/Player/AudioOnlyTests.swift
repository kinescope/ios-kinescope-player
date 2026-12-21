import XCTest
@testable import KinescopeSDK

final class AudioOnlyTests: XCTestCase {

    private let master = URL(string: "https://kinescope.io/a85a75ec/master.m3u8")!

    func testDefaultAudioRenditionIsResolvedAgainstMaster() {
        let playlist = """
        #EXTM3U
        #EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="audio/mp4a",NAME="Deutsch",LANGUAGE="de",URI="media.m3u8?quality=480&type=audio&lang=de"
        #EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="audio/mp4a",NAME="English",DEFAULT=YES,LANGUAGE="en",URI="media.m3u8?quality=480&type=audio&lang=en"
        #EXT-X-MEDIA:TYPE=SUBTITLES,GROUP-ID="subs",NAME="Русский",DEFAULT=YES,URI="media.m3u8?id=1&type=subtitle"
        #EXT-X-STREAM-INF:BANDWIDTH=1971736,CODECS="avc1.4D401F,mp4a.40.2",RESOLUTION=478x854,AUDIO="audio/mp4a"
        media.m3u8?quality=480&type=video
        """
        let url = KinescopeVideoPlayer.audioRenditionURL(in: playlist, master: master)
        XCTAssertEqual(url?.absoluteString, "https://kinescope.io/a85a75ec/media.m3u8?quality=480&type=audio&lang=en")
    }

    func testFirstAudioRenditionWithoutDefault() {
        let playlist = """
        #EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="a",NAME="One",URI="https://cdn.example/one.m3u8"
        #EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="a",NAME="Two",URI="two.m3u8"
        """
        let url = KinescopeVideoPlayer.audioRenditionURL(in: playlist, master: master)
        XCTAssertEqual(url?.absoluteString, "https://cdn.example/one.m3u8")
    }

    func testMuxedStreamHasNoAudioOnly() {
        let playlist = """
        #EXTM3U
        #EXT-X-STREAM-INF:BANDWIDTH=1000000,CODECS="avc1.4D401F,mp4a.40.2"
        video.m3u8
        """
        XCTAssertNil(KinescopeVideoPlayer.audioRenditionURL(in: playlist, master: master))
    }

    func testQualityNumberComesFromTheName() {
        XCTAssertEqual(KinescopeVideoPlayer.qualityNumber(in: "480p"), 480)
        XCTAssertEqual(KinescopeVideoPlayer.qualityNumber(in: " 1080p60 "), 1080)
        XCTAssertEqual(KinescopeVideoPlayer.qualityNumber(in: "2160"), 2160)
        XCTAssertNil(KinescopeVideoPlayer.qualityNumber(in: "Auto"))
        XCTAssertNil(KinescopeVideoPlayer.qualityNumber(in: "HD"))
    }

    func testLiveRenditionsComeFromTheMaster() {
        let playlist = "#EXTM3U\n#EXT-X-INDEPENDENT-SEGMENTS\n"
            + "#EXT-X-STREAM-INF:BANDWIDTH=2188000,RESOLUTION=1280x720,CODECS=\"mp4a.40.2,avc1.4D401F\"\r\n720p/media.m3u8\r\n"
            + "#EXT-X-STREAM-INF:BANDWIDTH=3283000,RESOLUTION=1920x1080,CODECS=\"mp4a.40.2,avc1.640028\"\r\n1080p/media.m3u8\r\n"
            + "#EXT-X-STREAM-INF:BANDWIDTH=1094000,RESOLUTION=640x360,CODECS=\"mp4a.40.2,avc1.4D401E\"\r\n360p/media.m3u8\r\n"
            + "#EXT-X-STREAM-INF:BANDWIDTH=1456000,RESOLUTION=852x480,CODECS=\"mp4a.40.2,avc1.4D401F\"\r\n480p/media.m3u8\r\n"
        let renditions = KinescopeVideoPlayer.streamRenditions(in: playlist)
        XCTAssertEqual(renditions.map(\.name), ["1080p", "720p", "480p", "360p"])
        XCTAssertEqual(renditions.map(\.height), [1080, 720, 480, 360])
    }

    func testPortraitRenditionIsNamedByTheShorterSide() {
        let playlist = "#EXT-X-STREAM-INF:BANDWIDTH=1971736,RESOLUTION=478x854,AUDIO=\"a\"\nmedia.m3u8"
        XCTAssertEqual(KinescopeVideoPlayer.streamRenditions(in: playlist).map(\.name), ["478p"])
    }

    func testAudioOnlyNames() {
        XCTAssertTrue(KinescopeVideoPlayer.isAudioOnlyName("audio"))
        XCTAssertTrue(KinescopeVideoPlayer.isAudioOnlyName(" Audio_Only "))
        XCTAssertTrue(KinescopeVideoPlayer.isAudioOnlyName(L10n.Player.audio))
        XCTAssertFalse(KinescopeVideoPlayer.isAudioOnlyName("720p"))
        XCTAssertFalse(KinescopeVideoPlayer.isAudioOnlyName(L10n.Player.auto))
    }
}

private protocol WeakListTestDelegate: AnyObject {}

final class WeakDelegateListTests: XCTestCase {

    private final class Listener: WeakListTestDelegate {}

    func testListDoesNotKeepDelegatesAlive() {
        var list = WeakDelegateList<WeakListTestDelegate>()
        weak var released: Listener?
        // The pool drains any autoreleased reference, so only the list could keep the listener.
        autoreleasepool {
            let listener = Listener()
            released = listener
            list.add(listener)
            list.add(listener)
            XCTAssertEqual(list.all.count, 1)
        }
        XCTAssertNil(released)
        XCTAssertTrue(list.all.isEmpty)
    }

    func testRemove() {
        var list = WeakDelegateList<WeakListTestDelegate>()
        let first = Listener()
        let second = Listener()
        list.add(first)
        list.add(second)
        list.remove(first)
        XCTAssertEqual(list.all.count, 1)
        XCTAssertTrue(list.all.first === second)
    }

}

final class SubtitleTitleTests: XCTestCase {

    func testLanguageNamedInDeviceLanguage() {
        let russian = Locale(identifier: "ru")
        XCTAssertEqual(KinescopeVideoSubtitle.title(for: "en", in: russian), "Английский")
        XCTAssertEqual(KinescopeVideoSubtitle.title(for: "ru", in: russian), "Русский")

        let english = Locale(identifier: "en")
        XCTAssertEqual(KinescopeVideoSubtitle.title(for: "en", in: english), "English")
        XCTAssertEqual(KinescopeVideoSubtitle.title(for: "ru", in: english), "Russian")
    }

    func testUnknownCodeStaysAsIs() {
        XCTAssertFalse(KinescopeVideoSubtitle.title(for: "zz", in: Locale(identifier: "en")).isEmpty)
    }

}
