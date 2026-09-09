import Foundation


struct RetrievedObjectFacts: Codable, Equatable, Sendable {
    var label: String
    var facts: [String]
    var safetyNotes: [String]
    var source: String?
    var sources: [RetrievedFactSource]? = nil

    nonisolated var promptContext: String {
        var lines = [
            "\(source ?? "Local") object facts for \(label):"
        ]
        lines.append(contentsOf: facts.map { "- \($0)" })

        if !safetyNotes.isEmpty {
            lines.append("Safety notes:")
            lines.append(contentsOf: safetyNotes.map { "- \($0)" })
        }

        return lines.joined(separator: "\n")
    }
}

struct RetrievedFactSource: Codable, Equatable, Sendable {
    var title: String
    var url: String
}
