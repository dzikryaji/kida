//
//  SwiftDataScannedItemRepository.swift
//  Kida
//
//  Created by Dzikry Aji Santoso on 08/07/26.
//

import Foundation
import SwiftData

final class SwiftDataScannedItemRepository: ScannedItemStoring {
    private let modelContext: ModelContext
    private let imageRepository: any ImageStoring

    init(modelContext: ModelContext, imageRepository: any ImageStoring = FileImageRepository()) {
        self.modelContext = modelContext
        self.imageRepository = imageRepository
    }

    func fetchAll(sortByDateDescending: Bool = true) throws -> [ScannedItem] {
        let sortDescriptor = SortDescriptor(
            \ScannedItem.date,
            order: sortByDateDescending ? .reverse : .forward
        )
        let descriptor = FetchDescriptor<ScannedItem>(sortBy: [sortDescriptor])
        return try modelContext.fetch(descriptor)
    }

    func imageData(for item: ScannedItem) -> Data? {
        imageRepository.load(item.imagePath)
    }

    func segmentedImageData(for item: ScannedItem) -> Data? {
        imageRepository.load(item.imageSegmentedPath)
    }

    @discardableResult
    func add(
        imageData: Data?,
        imageSegmentedData: Data?,
        itemDescription: String,
        objectName: String,
        date: Date = .now
    ) throws -> ScannedItem {
        let savedImagePath = imageData.flatMap { imageRepository.save($0) }
        let savedSegmentedPath = imageSegmentedData.flatMap { imageRepository.save($0) }
        let newItem = ScannedItem(
            imagePath: savedImagePath,
            imageSegmentedPath: savedSegmentedPath,
            itemDescription: itemDescription,
            objectName: objectName,
            date: date
        )

        modelContext.insert(newItem)
        try modelContext.save()
        return newItem
    }

    func delete(_ item: ScannedItem) throws {
        imageRepository.delete(item.imagePath)
        imageRepository.delete(item.imageSegmentedPath)
        modelContext.delete(item)
        try modelContext.save()
    }

}
