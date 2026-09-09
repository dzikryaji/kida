import Foundation
import SwiftData
import Testing
@testable import Kida

@Suite("Persistence adapters")
@MainActor
struct PersistenceAdapterTests {
    @Test("SwiftData preserves the live ScannedItem schema, round trip, and sort behavior")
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
        #expect(descending.map(\.id) == [newer.id, older.id])
        #expect(ascending.map(\.id) == [older.id, newer.id])

        let verificationContext = ModelContext(container)
        let persisted = try verificationContext.fetch(FetchDescriptor<ScannedItem>())
        let roundTripped = try #require(persisted.first { $0.id == older.id })
        #expect(roundTripped.objectName == "Mug")
        #expect(roundTripped.itemDescription == "Ceramic drink holder")
        #expect(roundTripped.date == olderDate)
        #expect(roundTripped.imagePath == nil)
        #expect(roundTripped.imageSegmentedPath == nil)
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

        repository.delete(jpegName)
        #expect(repository.load(jpegName) == nil)
    }

    @Test("SwiftData deletion removes associated image files")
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
        let firstImage = first.imagePath
        let firstSegment = first.imageSegmentedPath

        try repository.delete(first)
        #expect(images.load(firstImage) == nil)
        #expect(images.load(firstSegment) == nil)
        let afterSingleDelete = try repository.fetchAll(sortByDateDescending: true)
        #expect(afterSingleDelete.isEmpty)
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
