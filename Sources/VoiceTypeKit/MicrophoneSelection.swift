import Foundation

/// Decides which microphone a dictation should record from.
///
/// macOS makes a Bluetooth headset the default input the moment it connects,
/// but it is a poor dictation mic: opening it drops the headset from its music
/// profile to the call profile. Buffers full of exact zeros arrive while the
/// link renegotiates (so the first words are lost), and what follows is
/// call-quality audio that transcribes worse. The Mac's own mic has neither
/// problem, and using it leaves headset playback untouched.
public enum MicrophoneSelection {
    public struct Device: Sendable, Equatable {
        public enum Transport: Sendable, Equatable { case builtIn, bluetooth, other }

        public var id: String
        public var transport: Transport

        public init(id: String, transport: Transport) {
            self.id = id
            self.transport = transport
        }
    }

    /// The system default, unless that is a Bluetooth headset and the Mac's own
    /// mic can hear the user. A wired or USB mic is a deliberate choice and is
    /// always respected. With the lid closed the built-in mic is cut off, so
    /// the headset is the right answer there.
    public static func preferred(systemDefault: Device?, available: [Device],
                                 lidClosed: Bool) -> Device? {
        guard let systemDefault, systemDefault.transport == .bluetooth, !lidClosed else {
            return systemDefault
        }
        return available.first { $0.transport == .builtIn } ?? systemDefault
    }
}
