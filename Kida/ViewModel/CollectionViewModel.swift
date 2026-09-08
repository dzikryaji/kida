//
//  CollectionViewModel.swift
//  Kida
//
//  Created by Dzikry Aji Santoso on 08/07/26.
//

import Foundation
import Observation

@Observable
final class CollectionViewModel {
    var items: [ScannedItem] = []
    var errorMessage: String?

    private let repository: any ScannedItemStoring

    init(repository: any ScannedItemStoring) {
        self.repository = repository
        fetchItems()
    }

    func fetchItems(sortByDateDescending: Bool = true) {
        do {
            items = try repository.fetchAll(sortByDateDescending: sortByDateDescending)
        } catch {
            errorMessage = "Failed to fetch items: \(error.localizedDescription)"
            items = []
        }
    }

    func imageData(for item: ScannedItem) -> Data? {
        repository.imageData(for: item)
    }

    func segmentedImageData(for item: ScannedItem) -> Data? {
        repository.segmentedImageData(for: item)
    }

    func displayImageData(for item: ScannedItem) -> Data? {
        repository.segmentedImageData(for: item) ?? repository.imageData(for: item)
    }

    func deleteItem(_ item: ScannedItem) {
        do {
            try repository.delete(item)
            fetchItems()
        } catch {
            errorMessage = "Failed to delete item: \(error.localizedDescription)"
        }
    }

}
