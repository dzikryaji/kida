import Foundation
import SwiftData
import Testing
@testable import Kida

@Suite("Persistence adapters")
@MainActor
struct PersistenceAdapterTests {
    @Test("SwiftData preserves the ScannedItem schema, round trip, sort, search, and update behavior")
    func swiftDataRoundTrip() throws {
        let (container, context) = try makePersistence()
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let repository = SwiftDataScannedItemRepository(
            modelContext: context,
            imageRepository: FileImageRepository(directoryURL: directory)
        )
        let olderDate = Date(timeIntervalSince1970: 100)
        let newerDate = Date(timeIntervalSince1970: 200)

        let older = try repository.add(
            imageData: nil,
            imageSegmentedData: nil,
            itemDescription: "Ceramic drink holder",
            objectName: "Mug",
            date: olderDate
        )
        let newer = try repository.add(
            imageData: nil,
            imageSegmentedData: nil,
            itemDescription: "A bright toy",
            objectName: "Ball",
            date: newerDate
        )

        let descending = try repository.fetchAll(sortByDateDescending: true)
        let ascending = try repository.fetchAll(sortByDateDescending: false)
        let nameMatch = try repository.fetch(matching: "  mug  ")
        let descriptionMatch = try repository.fetch(matching: "DRINK")
        let emptyQuery = try repository.fetch(matching: "   ")
        #expect(descending.map(\.id) == [newer.id, older.id])
        #expect(ascending.map(\.id) == [older.id, newer.id])
        #expect(nameMatch.map(\.id) == [older.id])
        #expect(descriptionMatch.map(\.id) == [older.id])
        #expect(emptyQuery.count == 2)

        try repository.update(
            older,
            newImageData: nil,
            newImageSegmentedData: nil,
            itemDescription: "Updated description",
            objectName: "Cup",
            date: newerDate.addingTimeInterval(1)
        )

        let verificationContext = ModelContext(container)
        let persisted = try verificationContext.fetch(FetchDescriptor<ScannedItem>())
        let updated = try #require(persisted.first { $0.id == older.id })
        #expect(updated.objectName == "Cup")
        #expect(updated.itemDescription == "Updated description")
        #expect(updated.date == newerDate.addingTimeInterval(1))
        #expect(updated.imagePath == nil)
        #expect(updated.imageSegmentedPath == nil)
    }

    @Test("File images retain filename-only PNG, JPEG, and fallback extensions")
    func imageFilenameCompatibility() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let repository = FileImageRepository(directoryURL: directory)
        let png = Data([0x89, 0x50, 0x4E, 0x47, 0x01])
        let jpeg = Data([0xFF, 0xD8, 0xFF, 0x01])
        let unknown = Data([0x01, 0x02])

        let pngName = try #require(repository.save(png))
        let jpegName = try #require(repository.save(jpeg))
        let unknownName = try #require(repository.save(unknown))

        #expect(pngName.hasSuffix(".png"))
        #expect(jpegName.hasSuffix(".jpg"))
        #expect(unknownName.hasSuffix(".img"))
        #expect(!pngName.contains("/"))
        #expect(repository.load(pngName) == png)
        #expect(repository.load("missing.png") == nil)

        #expect(repository.replace(oldFilename: pngName, with: nil) == pngName)
        #expect(repository.load(pngName) == png)
        let replacement = try #require(repository.replace(oldFilename: pngName, with: jpeg))
        #expect(replacement != pngName)
        #expect(repository.load(pngName) == nil)
        #expect(repository.load(replacement) == jpeg)

        repository.delete(jpegName)
        #expect(repository.load(jpegName) == nil)
    }

    @Test("SwiftData deletion removes associated image files for one item and batches")
    func deleteSemantics() throws {
        let (_, context) = try makePersistence()
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let images = FileImageRepository(directoryURL: directory)
        let repository = SwiftDataScannedItemRepository(modelContext: context, imageRepository: images)

        let first = try repository.add(
            imageData: Data([0xFF, 0xD8, 0xFF]),
            imageSegmentedData: Data([0x89, 0x50, 0x4E, 0x47]),
            itemDescription: "first",
            objectName: "one",
            date: .now
        )
        let second = try repository.add(
            imageData: Data([0x01]),
            imageSegmentedData: nil,
            itemDescription: "second",
            objectName: "two",
            date: .now
        )
        let third = try repository.add(
            imageData: nil,
            imageSegmentedData: Data([0x02]),
            itemDescription: "third",
            objectName: "three",
            date: .now
        )
        let firstImage = first.imagePath
        let firstSegment = first.imageSegmentedPath
        let secondImage = second.imagePath
        let thirdSegment = third.imageSegmentedPath

        try repository.delete(first)
        #expect(images.load(firstImage) == nil)
        #expect(images.load(firstSegment) == nil)
        let afterSingleDelete = try repository.fetchAll(sortByDateDescending: true)
        #expect(afterSingleDelete.count == 2)

        try repository.delete([second, third])
        #expect(images.load(secondImage) == nil)
        #expect(images.load(thirdSegment) == nil)
        let afterBatchDelete = try repository.fetchAll(sortByDateDescending: true)
        #expect(afterBatchDelete.isEmpty)
    }

    @Test("An unavailable image directory preserves the historical nil failure contract")
    func imageWriteFailure() throws {
        let parent = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: parent) }
        let fileURL = parent.appendingPathComponent("not-a-directory")
        try Data([1]).write(to: fileURL)

        let repository = FileImageRepository(directoryURL: fileURL)

        #expect(repository.save(Data([2])) == nil)
        #expect(repository.load("missing.jpg") == nil)
    }

    private func makePersistence() throws -> (ModelContainer, ModelContext) {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: ScannedItem.self, configurations: configuration)
        return (container, ModelContext(container))
    }

    private func makeTemporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "KidaPersistenceTests-\(UUID().uuidString)",
                isDirectory: true
            )
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory
    }
}
