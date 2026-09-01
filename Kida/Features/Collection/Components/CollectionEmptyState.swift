import SwiftUI

struct CollectionEmptyState: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 48))
                .foregroundStyle(
                    Color(red: 0.31, green: 0.25, blue: 0.85).opacity(0.5)
                )

            Text("Your collection is empty")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.black.opacity(0.7))

            Text("Point your camera at an object\nto discover its story.")
                .font(.system(size: 14))
                .foregroundStyle(.black.opacity(0.5))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("collection.root")
    }
}
