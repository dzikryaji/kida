import Foundation


struct MacVLMConfiguration: Sendable {
    var baseURL: URL
    var token: String?
    var timeout: TimeInterval

    init(baseURL: URL, token: String? = nil, timeout: TimeInterval) {
        self.baseURL = baseURL
        self.token = token
        self.timeout = timeout
    }

    init?(info: [String: Any]) {
        let urlString = Self.trimmedString(info["VLMServerURL"])
        let token = Self.trimmedString(info["VLMServerToken"])
        let timeoutString = Self.trimmedString(info["VLMServerTimeout"])

        guard !urlString.isEmpty,
              !urlString.contains("$("),
              let url = URL(string: urlString),
              url.host?.isEmpty == false else {
            return nil
        }

        self.init(
            baseURL: url,
            token: token.isEmpty || token.contains("$(") ? nil : token,
            timeout: TimeInterval(timeoutString) ?? 15
        )
    }

    static func load() -> MacVLMConfiguration? {
        MacVLMConfiguration(info: Bundle.main.infoDictionary ?? [:])
    }

    private static func trimmedString(_ value: Any?) -> String {
        (value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}

enum MacVLMVisualUnderstandingError: LocalizedError {
    case missingConfiguration
    case missingImage

    var errorDescription: String? {
        switch self {
        case .missingConfiguration:
            return "Mac VLM server is not configured."
        case .missingImage:
            return "No object image is available for the Mac VLM server."
        }
    }
}

struct GeminiConfiguration: Sendable {
    var apiKey: String
    var modelID: String

    init(apiKey: String, modelID: String) {
        self.apiKey = apiKey
        self.modelID = modelID
    }

    init?(info: [String: Any]) {
        let apiKey = Self.trimmedString(info["GeminiAPIKey"])
        let modelID = Self.trimmedString(info["GeminiModelID"])

        guard !apiKey.isEmpty,
              !apiKey.contains("$(") else {
            return nil
        }

        self.init(
            apiKey: apiKey,
            modelID: modelID.isEmpty || modelID.contains("$(") ? "gemini-2.5-flash" : modelID
        )
    }

    static func load() -> GeminiConfiguration? {
        GeminiConfiguration(info: Bundle.main.infoDictionary ?? [:])
    }

    private static func trimmedString(_ value: Any?) -> String {
        (value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}

enum GeminiVisualUnderstandingError: LocalizedError {
    case missingConfiguration
    case missingImage
    case invalidURL
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .missingConfiguration:
            return "Gemini API key is not configured."
        case .missingImage:
            return "No object image is available for Gemini."
        case .invalidURL:
            return "Gemini URL could not be created."
        case .emptyResponse:
            return "Gemini returned no object description."
        }
    }
}
