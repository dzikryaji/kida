//
//  CloudAIConsent.swift
//  Kida
//

import Foundation

/// Whether the parent has agreed to let Kida send what the camera and microphone
/// capture to the third-party services that make the object talk.
///
/// App Store guideline 5.1.1(i) requires the app itself — not just the privacy
/// policy — to name the data, name the recipients, and take an explicit yes before
/// anything leaves the device. This is the single source of truth for that answer.
///
/// Kida stays usable either way: with consent it uses the cloud vision/voice tier,
/// without it everything falls back to the on-device path (`FoundationPersonaGenerator`
/// + `ObjectFactStore`), which is why every network provider gates on `isAllowed`
/// rather than the UI alone.
enum CloudAIConsent {
    enum State: String {
        /// Never asked, or asked and dismissed without an answer. No network tier runs.
        case undecided
        case allowed
        case denied
    }

    private static let storageKey = "cloudAIConsentState"

    /// Overridable so previews and the simulator can start from a clean slate.
    static var storage: UserDefaults = .standard

    static var current: State {
        guard let raw = storage.string(forKey: storageKey),
              let state = State(rawValue: raw) else {
            return .undecided
        }
        return state
    }

    /// The gate every cloud provider reads. Deliberately fails closed: anything other
    /// than an explicit `allowed` keeps the device offline.
    static var isAllowed: Bool {
        current == .allowed
    }

    static var hasBeenAsked: Bool {
        current != .undecided
    }

    static func set(_ state: State) {
        storage.set(state.rawValue, forKey: storageKey)
    }

    /// Names shown in the consent sheet and in Settings. Kept next to the gate so a new
    /// network call can't be added without a matching line here.
    static let recipients: [Recipient] = [
        Recipient(
            service: "Google Gemini",
            receives: "A photo of the object you scan",
            purpose: "Recognising what the object is",
            policyURL: URL(string: "https://policies.google.com/privacy")
        ),
        Recipient(
            service: "Apple Speech Recognition",
            receives: "Audio of the question your child asks",
            purpose: "Turning speech into text",
            policyURL: URL(string: "https://www.apple.com/legal/privacy/")
        ),
        Recipient(
            service: "ElevenLabs",
            receives: "The text of the object's reply",
            purpose: "Giving the object a voice",
            policyURL: URL(string: "https://elevenlabs.io/privacy")
        )
    ]

    struct Recipient: Identifiable {
        var service: String
        var receives: String
        var purpose: String
        var policyURL: URL?

        var id: String { service }
    }

    /// Vercel, deployed from the `imeldamayanti/kida-privacy` repo checked out at `docs/`.
    /// Must resolve publicly and match the URL in App Store Connect — App Review opens both.
    static let privacyPolicyURL = URL(string: "https://kida-privacy.vercel.app/")
}
