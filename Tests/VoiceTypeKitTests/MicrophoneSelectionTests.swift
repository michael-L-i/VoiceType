import XCTest
@testable import VoiceTypeKit

final class MicrophoneSelectionTests: XCTestCase {
    private let mac = MicrophoneSelection.Device(id: "mac", transport: .builtIn)
    private let airPods = MicrophoneSelection.Device(id: "airpods", transport: .bluetooth)
    private let usb = MicrophoneSelection.Device(id: "usb", transport: .other)

    private func pick(_ systemDefault: MicrophoneSelection.Device?,
                      from available: [MicrophoneSelection.Device],
                      lidClosed: Bool = false) -> MicrophoneSelection.Device? {
        MicrophoneSelection.preferred(systemDefault: systemDefault, available: available,
                                      lidClosed: lidClosed)
    }

    func testConnectingAHeadsetDoesNotTakeOverTheMic() {
        XCTAssertEqual(pick(mac, from: [mac]), mac)
        XCTAssertEqual(pick(airPods, from: [airPods, usb, mac]), mac)
    }

    func testHeadsetIsUsedWhenTheBuiltInMicCannotHear() {
        XCTAssertEqual(pick(airPods, from: [airPods, mac], lidClosed: true), airPods)
        XCTAssertEqual(pick(airPods, from: [airPods, usb]), airPods)
    }

    func testWiredMicIsRespected() {
        XCTAssertEqual(pick(usb, from: [usb, mac, airPods]), usb)
    }

    func testNoInputAtAll() {
        XCTAssertNil(pick(nil, from: []))
    }
}

final class SpeechGateTests: XCTestCase {
    private func buffer(_ parts: [(level: Float, seconds: Double)]) -> PCMBuffer {
        // Alternating sign at a fixed level: RMS equals the level exactly.
        let samples = parts.flatMap { part in
            (0..<Int(part.seconds * 16_000)).map { $0 % 2 == 0 ? part.level : -part.level }
        }
        return PCMBuffer(samples: samples, sampleRate: 16_000)
    }

    func testQuietPhraseInsideALongPauseIsKept() {
        let audio = buffer([(0.0005, 6), (0.006, 0.8), (0.0005, 6)])
        XCTAssertLessThan(audio.rms, 0.002, "the whole-buffer average would drop this")
        XCTAssertTrue(audio.mayContainSpeech)
    }

    func testRoomNoiseAndSilenceAreDropped() {
        XCTAssertFalse(buffer([(0.0012, 5)]).mayContainSpeech)
        XCTAssertFalse(buffer([(0, 5)]).mayContainSpeech)
    }

    func testKeyClickIsNotSpeech() {
        XCTAssertFalse(buffer([(0.0005, 2), (0.01, 0.02), (0.0005, 2)]).mayContainSpeech)
    }

    func testAccidentalTapIsDropped() {
        XCTAssertFalse(buffer([(0.1, 0.2)]).mayContainSpeech)
    }

    func testSpeechAtTheVeryEndIsHeard() {
        XCTAssertTrue(buffer([(0.0005, 10.1), (0.01, 0.3)]).mayContainSpeech)
    }
}
