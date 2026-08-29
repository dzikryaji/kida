import Foundation

#if canImport(FoundationModels)
import FoundationModels

@available(iOS 26.0, *)
@Generable(description: "A kid-safe search request for extra facts about the scanned object.")
struct ObjectFactSearchArguments {
    @Guide(description: "A short search question about the scanned object, rewritten by the model. Do not include private data, unsafe requests, or the child's full sentence.")
    var searchQuestion: String
}

@available(iOS 26.0, *)
struct ObjectFactSearchTool: FoundationModels.Tool {
    typealias Arguments = ObjectFactSearchArguments
    typealias Output = String

    let persona: ObjectPersona
    let childQuestion: String
    let searchService: ObjectFactSearchService

    var name: String { "searchObjectFacts" }

    var description: String {
        "Search for kid-safe educational facts about the scanned object when the card and conversation are not enough."
    }

    func call(arguments: ObjectFactSearchArguments) async throws -> String {
        let remoteRetrieverAvailable = await searchService.remoteRetriever.isAvailable
        AIDebugLogger.trace("AFM tool call searchObjectFacts", """
        object=\(persona.objectLabel)
        childQuestion=\(childQuestion)
        searchQuestion=\(arguments.searchQuestion)
        remoteRetrieverAvailable=\(remoteRetrieverAvailable)
        """)
        return try await searchService.search(
            searchQuestion: arguments.searchQuestion,
            childQuestion: childQuestion,
            persona: persona
        )
    }
}
#endif
