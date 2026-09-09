import Foundation
import UIKit


struct CollectionSaveInput: @unchecked Sendable {
    let image: CapturedImagePayload?
    let rawImageData: Data?
    let segmentation: ObjectSegmentation?
    let itemDescription: String
    let objectName: String
}

struct CollectionSaveResult: Sendable {
    let stickerData: Data?
}

enum CollectionSavingError: Error, Equatable {
    case staleScan
}

@MainActor
final class CollectionSavingUseCase {
    private let stickerProvider: any StickerProviding
    private var cachedStickerData: Data?

    init(stickerProvider: any StickerProviding) {
        self.stickerProvider = stickerProvider
    }

    func save(
        input: CollectionSaveInput,
        in repository: any ScannedItemStoring,
        isCurrent: @escaping @MainActor () -> Bool
    ) async throws -> CollectionSaveResult {
        guard isCurrent() else { throw CollectionSavingError.staleScan }
        let stickerData = await makeStickerData(
            image: input.image,
            segmentation: input.segmentation
        )
        try Task.checkCancellation()
        guard isCurrent() else { throw CollectionSavingError.staleScan }

        try repository.add(
            imageData: input.rawImageData,
            imageSegmentedData: stickerData,
            itemDescription: input.itemDescription,
            objectName: input.objectName,
            date: .now
        )
        return CollectionSaveResult(stickerData: stickerData)
    }

    func makeStickerData(
        image: CapturedImagePayload?,
        segmentation: ObjectSegmentation?
    ) async -> Data? {
        if let cachedStickerData { return cachedStickerData }
        guard let image else {
            AIDebugLogger.trace("Collection sticker request", "No captured image available")
            return nil
        }

        AIDebugLogger.trace("Collection sticker request", """
        imageAvailable=true
        segmentationAvailable=\(segmentation != nil)
        """)
        guard let sticker = await stickerProvider.makeSticker(
            from: image.image,
            targetBox: segmentation?.boundingBox,
            focusPoint: segmentation?.centroid
        ), let data = sticker.pngData() else {
            AIDebugLogger.trace(
                "Collection sticker response",
                "No sticker returned; saving raw image only"
            )
            return nil
        }

        cachedStickerData = data
        AIDebugLogger.trace("Collection sticker response", "bytes=\(data.count)")
        return data
    }

    func reset() {
        cachedStickerData = nil
    }
}
