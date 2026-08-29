import Foundation


struct ObjectFactStore: Sendable {
    private let entries: [ObjectFactEntry] = [
        ObjectFactEntry(
            label: "bottle",
            aliases: ["water bottle", "flask", "container"],
            facts: [
                "Bottles hold liquids so people can carry drinks.",
                "A cap or lid helps stop spills.",
                "Bottles can be made from plastic, glass, or metal.",
                "Reusable bottles can reduce trash."
            ],
            safetyNotes: [
                "Do not suggest drinking unknown liquids.",
                "Suggest asking an adult before opening sealed containers."
            ]
        ),
        ObjectFactEntry(
            label: "cup",
            aliases: ["mug", "teacup", "glass"],
            facts: [
                "Cups hold drinks and make sipping easier.",
                "A handle can protect fingers from warm drinks.",
                "Wide cups are easier to tip than bottles.",
                "Cups can be ceramic, plastic, glass, paper, or metal."
            ],
            safetyNotes: [
                "Do not suggest touching hot drinks.",
                "Mention adult help for broken glass or sharp ceramic pieces."
            ]
        ),
        ObjectFactEntry(
            label: "book",
            aliases: ["notebook", "binder", "comic book"],
            facts: [
                "Books store stories, pictures, and ideas on pages.",
                "Pages are usually read in order so the idea can grow step by step.",
                "A cover helps protect pages.",
                "Books can teach facts or tell imaginary stories."
            ],
            safetyNotes: [
                "Encourage gentle page turning instead of tearing pages."
            ]
        ),
        ObjectFactEntry(
            label: "plant",
            aliases: ["potted plant", "houseplant", "flower"],
            facts: [
                "Many plants use sunlight to make food.",
                "Roots help plants drink water from soil.",
                "Leaves help plants breathe and catch light.",
                "Plants grow slowly with light, water, air, and care."
            ],
            safetyNotes: [
                "Do not suggest eating leaves or berries.",
                "Suggest asking an adult before watering or touching unknown plants."
            ]
        ),
        ObjectFactEntry(
            label: "chair",
            aliases: ["seat", "stool"],
            facts: [
                "Chairs support people while they sit.",
                "Chair legs spread weight down to the floor.",
                "A backrest helps people lean and rest.",
                "Some chairs roll, fold, spin, or rock."
            ],
            safetyNotes: [
                "Do not suggest climbing or standing on chairs."
            ]
        ),
        ObjectFactEntry(
            label: "toy",
            aliases: ["doll", "figurine", "plush", "teddy"],
            facts: [
                "Toys help kids imagine, practice, and tell stories.",
                "Different toy shapes can teach colors, balance, and movement.",
                "Soft toys are often made with fabric and stuffing.",
                "Building toys can help people learn patterns."
            ],
            safetyNotes: [
                "Mention adult help if a toy has tiny parts or batteries."
            ]
        ),
        ObjectFactEntry(
            label: "bag",
            aliases: ["backpack", "handbag", "purse"],
            facts: [
                "Bags carry objects from one place to another.",
                "Straps help spread weight across hands, shoulders, or backs.",
                "Pockets keep small items easier to find.",
                "Bags can be made from fabric, leather, paper, or plastic."
            ],
            safetyNotes: [
                "Do not suggest looking inside someone else's bag without permission."
            ]
        ),
        ObjectFactEntry(
            label: "phone",
            aliases: ["smartphone", "mobile phone"],
            facts: [
                "Phones can send messages, make calls, and show pictures.",
                "A touchscreen senses taps from fingers.",
                "Phones use batteries, tiny chips, speakers, cameras, and antennas.",
                "Apps are small programs that help a phone do jobs."
            ],
            safetyNotes: [
                "Remind children to ask an adult before calling, sharing photos, or opening apps."
            ]
        ),
        ObjectFactEntry(
            label: "laptop",
            aliases: ["computer", "notebook computer"],
            facts: [
                "Laptops are portable computers with screens and keyboards.",
                "Computers follow instructions called programs.",
                "A keyboard helps people write letters and commands.",
                "Laptops use batteries so they can work away from a wall plug."
            ],
            safetyNotes: [
                "Suggest adult help before changing settings or sharing information online."
            ]
        ),
        ObjectFactEntry(
            label: "pen",
            aliases: ["pencil", "marker"],
            facts: [
                "Pens and pencils make marks so people can write or draw.",
                "Ink pens use liquid color that flows to a tiny tip.",
                "Pencils use graphite, which can be erased from paper.",
                "Markers often make wider, brighter lines."
            ],
            safetyNotes: [
                "Do not suggest drawing on skin, walls, screens, or furniture."
            ]
        ),
        ObjectFactEntry(
            label: "table",
            aliases: ["desk"],
            facts: [
                "Tables hold objects at a useful height.",
                "A flat top gives people a place to work, eat, draw, or build.",
                "Table legs carry weight down to the floor.",
                "Desks are tables often used for reading, writing, or computers."
            ],
            safetyNotes: [
                "Do not suggest climbing or sitting on tables."
            ]
        )
    ]

    nonisolated init() {}

    nonisolated func retrieve(
        for persona: ObjectPersona,
        question: String,
        limit: Int = 4
    ) -> RetrievedObjectFacts {
        let labelCandidates = [
            persona.objectIntelligence?.primaryLabel,
            persona.objectLabel
        ].compactMap { $0 }.map(ObjectLabelNormalizer.normalize)

        return retrieve(labelCandidates: labelCandidates, question: question, limit: limit)
    }

    nonisolated func retrieve(
        for detectedObject: DetectedObject,
        question: String? = nil,
        limit: Int = 4
    ) -> RetrievedObjectFacts {
        let labelCandidates = [
            detectedObject.objectIntelligence?.primaryLabel,
            detectedObject.label
        ].compactMap { $0 }.map(ObjectLabelNormalizer.normalize) + detectedObject.alternatives.map(ObjectLabelNormalizer.normalize)

        return retrieve(labelCandidates: labelCandidates, question: question ?? "", limit: limit)
    }

    nonisolated private func retrieve(
        labelCandidates: [String],
        question: String,
        limit: Int
    ) -> RetrievedObjectFacts {
        let selectedEntry = entries
            .map { entry in
                (entry: entry, score: entry.score(for: labelCandidates))
            }
            .sorted { lhs, rhs in lhs.score > rhs.score }
            .first { $0.score > 0 }?
            .entry

        guard let selectedEntry else {
            return RetrievedObjectFacts(
                label: labelCandidates.first ?? "object",
                facts: [
                    "Every object has a shape, a material, and a job.",
                    "Looking closely can reveal color, texture, parts, and clues."
                ],
                safetyNotes: [
                    "Avoid telling a child to taste, open, climb, or use unknown objects without an adult."
                ]
            )
        }

        return RetrievedObjectFacts(
            label: selectedEntry.label,
            facts: selectedEntry.rankedFacts(for: question, limit: limit),
            safetyNotes: selectedEntry.safetyNotes
        )
    }
}
private struct ObjectFactEntry: Sendable {
    var label: String
    var aliases: [String]
    var facts: [String]
    var safetyNotes: [String]

    nonisolated func score(for labelCandidates: [String]) -> Int {
        let terms = Set(([label] + aliases).map(ObjectLabelNormalizer.normalize))
        return labelCandidates.reduce(0) { score, candidate in
            terms.contains(candidate) || terms.contains(where: { candidate.contains($0) || $0.contains(candidate) })
                ? score + 4
                : score
        }
    }

    nonisolated func rankedFacts(for question: String, limit: Int) -> [String] {
        let queryTokens = Set(Self.tokens(in: question))
        guard !queryTokens.isEmpty else {
            return Array(facts.prefix(limit))
        }

        let ranked = facts
            .enumerated()
            .map { index, fact in
                let overlap = Set(Self.tokens(in: fact)).intersection(queryTokens).count
                return (fact: fact, score: overlap, index: index)
            }
            .sorted {
                if $0.score == $1.score {
                    return $0.index < $1.index
                }

                return $0.score > $1.score
            }

        return Array(ranked.prefix(limit).map(\.fact))
    }

    nonisolated private static func tokens(in text: String) -> [String] {
        text.lowercased()
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
            .filter { $0.count > 2 }
    }
}
