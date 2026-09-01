import SwiftUI

struct CollectionGrid: View {
    let items: [ScannedItem]
    let rawImage: (ScannedItem) -> UIImage?
    let stickerImage: (ScannedItem) -> UIImage?
    @Binding var isDetailPresented: Bool
    let onRequestDelete: (ScannedItem) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 24) {
                ForEach(items) { item in
                    let rawImage = rawImage(item)
                    let stickerImage = stickerImage(item)

                    NavigationLink {
                        CollectionDetail(
                            item: item,
                            rawImage: rawImage,
                            stickerImage: stickerImage
                        )
                        .onAppear { isDetailPresented = true }
                        .onDisappear { isDetailPresented = false }
                    } label: {
                        CollectionCard(
                            item: item,
                            rawImage: rawImage,
                            stickerImage: stickerImage
                        )
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            onRequestDelete(item)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }
}
