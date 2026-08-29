import Testing
import UIKit
@testable import Kida


@Suite("Collection saving")
struct CollectionSavingUseCaseTests {
    @MainActor
    @Test("Sticker and raw image are saved together")
    func stickerSuccess() async throws {
        let sticker = FakeStickerProvider()
        sticker.result = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in }
        let store = FakeScannedItemStore()
        let useCase = CollectionSavingUseCase(stickerProvider: sticker)

        let result = try await useCase.save(
            input: fixtureInput(rawData: Data([1, 2, 3])),
            in: store,
            isCurrent: { true }
        )

        #expect(result.stickerData != nil)
        #expect(store.addedImageData == Data([1, 2, 3]))
        #expect(store.addedSegmentedData == result.stickerData)
        #expect(sticker.callCount == 1)
    }

    @MainActor
    @Test("Unavailable sticker and missing image retain raw-only save semantics")
    func fallbackAndMissingImage() async throws {
        let store = FakeScannedItemStore()
        let useCase = CollectionSavingUseCase(stickerProvider: FakeStickerProvider())
        let result = try await useCase.save(
            input: fixtureInput(rawData: nil, image: nil),
            in: store,
            isCurrent: { true }
        )

        #expect(result.stickerData == nil)
        #expect(store.items.count == 1)
        #expect(store.addedImageData == nil)
    }

    @MainActor
    @Test("Repository errors propagate without reporting success")
    func repositoryFailure() async {
        let store = FakeScannedItemStore()
        store.addError = FakeScannedItemStore.Failure.expected
        let useCase = CollectionSavingUseCase(stickerProvider: FakeStickerProvider())

        await #expect(throws: FakeScannedItemStore.Failure.self) {
            _ = try await useCase.save(
                input: fixtureInput(rawData: Data([1])),
                in: store,
                isCurrent: { true }
            )
        }
    }

    @MainActor
    @Test("Cancelled or stale scan cannot persist")
    func staleScan() async {
        let store = FakeScannedItemStore()
        let useCase = CollectionSavingUseCase(stickerProvider: FakeStickerProvider())

        await #expect(throws: CollectionSavingError.staleScan) {
            _ = try await useCase.save(
                input: fixtureInput(rawData: Data([1])),
                in: store,
                isCurrent: { false }
            )
        }
        #expect(store.items.isEmpty)
    }

    @MainActor
    private func fixtureInput(
        rawData: Data?,
        image: UIImage? = UIImage()
    ) -> CollectionSaveInput {
        CollectionSaveInput(
            image: image.map { CapturedImagePayload(image: $0) },
            rawImageData: rawData,
            segmentation: nil,
            itemDescription: "A cup",
            objectName: "Cup"
        )
    }
}
