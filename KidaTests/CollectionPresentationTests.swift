import Foundation
import SwiftUI
import Testing
@testable import Kida

@MainActor
struct CollectionPresentationTests {
    @Test("Collection rendering accepts an injected view model")
    func renderingAcceptsInjectedViewModel() {
        let store = CollectionPresentationStore()
        let viewModel = CollectionViewModel(repository: store)

        _ = CollectionView(
            viewModel: viewModel,
            isDetailPresented: .constant(false)
        )
    }

    @Test("Collection requests newest-first ordering")
    func requestsNewestFirstOrdering() {
        let store = CollectionPresentationStore()

        _ = CollectionViewModel(repository: store)

        #expect(store.sortRequests == [true])
    }

    @Test("Sticker data is preferred and raw data remains the fallback")
    func displayImageFallback() {
        let item = ScannedItem(objectName: "Cup")
        let store = CollectionPresentationStore()
        store.rawData = Data([1])
        let viewModel = CollectionViewModel(repository: store)

        #expect(viewModel.displayImageData(for: item) == Data([1]))

        store.stickerData = Data([2])
        #expect(viewModel.displayImageData(for: item) == Data([2]))
    }

    @Test("Confirmed deletion refreshes the rendered items")
    func deleteRefreshesItems() {
        let item = ScannedItem(objectName: "Cup")
        let store = CollectionPresentationStore()
        store.items = [item]
        let viewModel = CollectionViewModel(repository: store)

        viewModel.deleteItem(item)

        #expect(store.deletedIDs == [item.id])
        #expect(viewModel.items.isEmpty)
    }
}

@MainActor
private final class CollectionPresentationStore: ScannedItemStoring {
    var items: [ScannedItem] = []
    var sortRequests: [Bool] = []
    var rawData: Data?
    var stickerData: Data?
    var deletedIDs: [UUID] = []

    func fetchAll(sortByDateDescending: Bool) throws -> [ScannedItem] {
        sortRequests.append(sortByDateDescending)
        return items
    }
    func fetch(matching query: String) throws -> [ScannedItem] { items }
    func imageData(for item: ScannedItem) -> Data? { rawData }
    func segmentedImageData(for item: ScannedItem) -> Data? { stickerData }
    func add(imageData: Data?, imageSegmentedData: Data?, itemDescription: String, objectName: String, date: Date) throws -> ScannedItem { ScannedItem() }
    func update(_ item: ScannedItem, newImageData: Data?, newImageSegmentedData: Data?, itemDescription: String?, objectName: String?, date: Date?) throws {}
    func delete(_ item: ScannedItem) throws { deletedIDs.append(item.id); items.removeAll { $0.id == item.id } }
    func delete(_ items: [ScannedItem]) throws {
        items.forEach { deletedIDs.append($0.id) }
        self.items.removeAll { item in items.contains { $0.id == item.id } }
    }
}
