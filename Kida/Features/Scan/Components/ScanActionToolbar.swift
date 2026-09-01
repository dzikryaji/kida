import SwiftUI

struct ScanActionToolbar: ToolbarContent {
    let showsActions: Bool
    let isDisabled: Bool
    let onClose: () -> Void
    let onSave: () -> Void

    var body: some ToolbarContent {
        if showsActions {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: onClose) {
                    Label("Close", systemImage: "xmark")
                }
                .accessibilityIdentifier("scan.close")
                .disabled(isDisabled)
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onSave) {
                    Label("Save", systemImage: "square.and.arrow.down")
                }
                .accessibilityIdentifier("scan.save")
                .disabled(isDisabled)
            }
        }
    }
}
