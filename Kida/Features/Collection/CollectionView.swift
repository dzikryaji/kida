import SwiftUI

struct CollectionView: View {
    let viewModel: CollectionViewModel
    @Binding var isDetailPresented: Bool
    @State private var itemToDelete: ScannedItem?

    var body: some View {
        NavigationStack {
            VStack {
                CollectionHeader()

                if viewModel.items.isEmpty {
                    CollectionEmptyState()
                } else {
                    CollectionGrid(
                        items: viewModel.items,
                        rawImage: { item in
                            viewModel.imageData(for: item).flatMap(UIImage.init)
                        },
                        stickerImage: { item in
                            viewModel.segmentedImageData(for: item).flatMap(UIImage.init)
                        },
                        isDetailPresented: $isDetailPresented,
                        onRequestDelete: { item in
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                itemToDelete = item
                            }
                        }
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                Color(red: 0.93, green: 0.92, blue: 0.98)
                    .ignoresSafeArea()
            )
            .overlay {
                if let item = itemToDelete {
                    DeleteConfirmationOverlay(
                        itemName: item.objectName,
                        onDelete: {
                            viewModel.deleteItem(item)
                            dismissDeleteConfirmation()
                        },
                        onCancel: dismissDeleteConfirmation
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }
            }
        }
    }

    private func dismissDeleteConfirmation() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            itemToDelete = nil
        }
    }
}
