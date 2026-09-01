import SwiftData
import SwiftUI

/// Adapts SwiftData at the feature composition edge. Rendering stays in
/// `CollectionView`, which receives an already composed view model.
struct CollectionScene: View {
    @Binding var isDetailPresented: Bool
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: CollectionViewModel?

    var body: some View {
        Group {
            if let viewModel {
                CollectionView(
                    viewModel: viewModel,
                    isDetailPresented: $isDetailPresented
                )
            } else {
                Color(red: 0.93, green: 0.92, blue: 0.98)
                    .ignoresSafeArea()
            }
        }
        .onAppear {
            if let viewModel {
                viewModel.fetchItems()
            } else {
                viewModel = CollectionViewModel(
                    repository: SwiftDataScannedItemRepository(modelContext: modelContext)
                )
            }
        }
    }
}

#Preview {
    CollectionScene(isDetailPresented: .constant(false))
        .modelContainer(for: ScannedItem.self, inMemory: true)
}
