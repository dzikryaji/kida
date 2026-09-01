import SwiftUI

struct ScanConfirmationLayer: View {
    let showsSave: Bool
    let showsClose: Bool
    let itemName: String
    let itemImage: Image
    let isSaving: Bool
    let onSave: () -> Void
    let onDismissSave: () -> Void
    let onRemove: () -> Void
    let onDismissClose: () -> Void

    var body: some View {
        Group {
            if showsSave && !showsClose {
                SaveConfirmationOverlay(
                    itemName: itemName,
                    itemImage: itemImage,
                    isSaving: isSaving,
                    onYes: onSave,
                    onNotNow: onDismissSave
                )
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }

            if !showsSave && showsClose {
                CloseConfirmationOverlay(
                    itemName: itemName,
                    onYes: onRemove,
                    onNotNow: onDismissClose
                )
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
    }
}
