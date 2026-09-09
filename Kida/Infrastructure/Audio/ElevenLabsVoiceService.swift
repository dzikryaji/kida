import Foundation

struct ElevenLabsConfiguration: Equatable, Sendable {
    var apiKey: String

    static func load() -> ElevenLabsConfiguration? {
        parse(Bundle.main.infoDictionary ?? [:])
    }

    static func parse(_ values: [String: Any]) -> ElevenLabsConfiguration? {
        let key = (values["ElevenLabsAPIKey"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !key.isEmpty, !key.contains("$(") else { return nil }
        return ElevenLabsConfiguration(apiKey: key)
    }
}

enum ElevenLabsVoiceError: Error, Equatable {
    case unavailable
    case emptyText
    case unacceptableStatus(statusCode: Int, body: String)
}

@MainActor
final class ElevenLabsVoiceService: VoiceSynthesizing {
    var isAvailable: Bool { configuration != nil }

    private let configuration: ElevenLabsConfiguration?
    private let transport: any HTTPTransport

    private static let woman: [String: String] = [
        "happy": "XfNU2rGpBa01ckF309OY",
        "angry": "yhFUAoS32gPDJFQHbH68",
        "sad": "L0yTtpRXzdyzQlzALhgD",
    ]
    private static let man: [String: String] = [
        "happy": "TwDvT7Iy9phe6BzylUWu",
        "angry": "IjnA9kwZJHJ20Fp7Vmy6",
        "sad": "GzE4TcXfh9rYCU9gVgPp",
    ]
    private static let fallbackWoman: [String: String] = [
        "happy": "EXAVITQu4vr4xnSDxMaL",
        "angry": "EXAVITQu4vr4xnSDxMaL",
        "sad": "EXAVITQu4vr4xnSDxMaL",
    ]
    private static let fallbackMan: [String: String] = [
        "happy": "ErXwobaYiN019PkySvjV",
        "angry": "ErXwobaYiN019PkySvjV",
        "sad": "ErXwobaYiN019PkySvjV",
    ]

    convenience init() {
        self.init(configuration: ElevenLabsConfiguration.load(), transport: URLSession.shared)
    }

    init(
        configuration: ElevenLabsConfiguration?,
        transport: any HTTPTransport
    ) {
        self.configuration = configuration
        self.transport = transport
    }

    func synthesize(
        text: String,
        voiceIdentityEmotion: Emotion,
        voiceGender: VoiceGender,
        voiceFamily: VoiceFamily
    ) async throws -> Data {
        guard let configuration else { throw ElevenLabsVoiceError.unavailable }
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { throw ElevenLabsVoiceError.emptyText }

        let preferredTable = voiceGender == .woman ? Self.woman : Self.man
        let fallbackTable = voiceGender == .woman ? Self.fallbackWoman : Self.fallbackMan
        let voiceKey = voiceIdentityEmotion.voiceKey
        let preferredID = preferredTable[voiceKey] ?? preferredTable["happy"] ?? ""
        let fallbackID = fallbackTable[voiceKey] ?? fallbackTable["happy"] ?? preferredID

        do {
            return try await requestAudio(
                text: body,
                voiceID: preferredID,
                voiceFamily: voiceFamily,
                apiKey: configuration.apiKey
            )
        } catch let error as ElevenLabsVoiceError {
            guard case .unacceptableStatus = error, fallbackID != preferredID else { throw error }
            return try await requestAudio(
                text: body,
                voiceID: fallbackID,
                voiceFamily: voiceFamily,
                apiKey: configuration.apiKey
            )
        }
    }

    private func requestAudio(
        text: String,
        voiceID: String,
        voiceFamily: VoiceFamily,
        apiKey: String
    ) async throws -> Data {
        let url = URL(string: "https://api.elevenlabs.io/v1/text-to-speech/\(voiceID)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue(apiKey, forHTTPHeaderField: "xi-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("audio/mpeg", forHTTPHeaderField: "Accept")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "text": text,
            "model_id": "eleven_multilingual_v2",
            "voice_settings": Self.voiceSettings(for: voiceFamily),
        ])

        let (data, response) = try await transport.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            let body = String(data: data, encoding: .utf8) ?? "<non-utf8 \(data.count) bytes>"
            throw ElevenLabsVoiceError.unacceptableStatus(
                statusCode: status,
                body: body.replacingOccurrences(of: "\n", with: " ")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        return data
    }

    private static func voiceSettings(for family: VoiceFamily) -> [String: Double] {
        switch family {
        case .bright: return ["stability": 0.42, "similarity_boost": 0.8]
        case .gentle: return ["stability": 0.58, "similarity_boost": 0.82]
        case .confident: return ["stability": 0.48, "similarity_boost": 0.86]
        case .careful: return ["stability": 0.66, "similarity_boost": 0.84]
        }
    }
}
