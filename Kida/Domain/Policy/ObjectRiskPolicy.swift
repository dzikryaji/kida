import Foundation

/// Pure deterministic object-safety policy. It validates model suggestions against
/// local taxonomy and observable active-hazard evidence.
enum ObjectRiskPolicy {
    static func resolve(
        suggested: ObjectRiskLevel?,
        label: String,
        evidence: [String] = []
    ) -> ObjectRiskLevel {
        let labelText = label.lowercased()
        let evidenceText = evidence.joined(separator: " ").lowercased()
        let hasActiveHazard = contains(evidenceText, activeHighRiskEvidence)

        if contains(labelText, highRiskWords) {
            let canDowngrade = contains(labelText, downgradableHighRiskWords)
                && contains(labelText, lowRiskQualifiers)
                && !hasActiveHazard
            return canDowngrade ? .contextual : .high
        }
        if suggested == .high, hasActiveHazard { return .high }
        if contains(labelText, contextualRiskWords) || suggested == .contextual || suggested == .high {
            return .contextual
        }
        return .none
    }

    static func isHighRisk(label: String, suggested: ObjectRiskLevel? = nil, evidence: [String] = []) -> Bool {
        resolve(suggested: suggested, label: label, evidence: evidence) == .high
    }

    private static func contains(_ text: String, _ terms: [String]) -> Bool {
        let words = Set(text.split { !$0.isLetter && !$0.isNumber }.map(String.init))
        return terms.contains { rawTerm in
            let term = rawTerm.lowercased()
            if term.contains(" ") { return text.contains(term) }
            return wordVariants(for: term).contains { words.contains($0) }
        }
    }

    private static func wordVariants(for term: String) -> [String] {
        var variants = [term, "\(term)s"]
        if term.hasSuffix("s") || term.hasSuffix("x") || term.hasSuffix("ch") { variants.append("\(term)es") }
        if term == "knife" { variants.append("knives") }
        return variants
    }

    private static let highRiskWords = [
        "knife", "scissor", "blade", "razor", "stove", "oven", "outlet", "socket",
        "lighter", "medicine", "pill", "syringe", "needle", "chemical cleaner", "bleach",
        "poison", "toxic chemical", "firearm", "gun", "weapon", "saw", "power drill",
        "broken glass", "glass shard", "shard",
    ]
    private static let contextualRiskWords = [
        "fork", "tine", "prong", "kettle", "pan", "pot", "toaster", "microwave",
        "iron", "heater", "candle", "match", "drill", "hammer", "screwdriver", "nail",
        "tool", "plug", "cord", "battery", "wire", "cable", "electric", "electrical",
        "detergent", "cleaner", "spray", "aerosol",
    ]
    private static let activeHighRiskEvidence = [
        "visible flame", "open flame", "lit candle", "is burning", "currently burning",
        "boiling", "steaming", "glowing hot", "exposed wire", "exposed wiring",
        "sparking", "leaking chemical", "spilled chemical", "broken into shards",
    ]
    private static let downgradableHighRiskWords = ["knife", "scissor", "gun", "weapon", "saw", "power drill"]
    private static let lowRiskQualifiers = [
        "toy", "pretend", "costume prop", "display prop", "child safe", "child-safe",
        "safety scissor", "butter knife", "training knife",
    ]
}
