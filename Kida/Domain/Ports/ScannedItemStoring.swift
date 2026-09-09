import Foundation

protocol ImageStoring: AnyObject {
    func save(_ data: Data) -> String?
    func load(_ filename: String?) -> Data?
    func delete(_ filename: String?)
}

protocol ScannedItemStoring {
    func fetchAll(sortByDateDescending: Bool) throws -> [ScannedItem]
    func imageData(for item: ScannedItem) -> Data?
    func segmentedImageData(for item: ScannedItem) -> Data?
    @discardableResult
    func add(
        imageData: Data?,
        imageSegmentedData: Data?,
        itemDescription: String,
        objectName: String,
        date: Date
    ) throws -> ScannedItem
    func delete(_ item: ScannedItem) throws
}
