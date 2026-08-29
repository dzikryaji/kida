import Foundation

protocol ImageStoring: AnyObject {
    func save(_ data: Data) -> String?
    func load(_ filename: String?) -> Data?
    func delete(_ filename: String?)
    func replace(oldFilename: String?, with newData: Data?) -> String?
}

protocol ScannedItemStoring {
    func fetchAll(sortByDateDescending: Bool) throws -> [ScannedItem]
    func fetch(matching query: String) throws -> [ScannedItem]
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
    func update(
        _ item: ScannedItem,
        newImageData: Data?,
        newImageSegmentedData: Data?,
        itemDescription: String?,
        objectName: String?,
        date: Date?
    ) throws
    func delete(_ item: ScannedItem) throws
    func delete(_ items: [ScannedItem]) throws
}
