import SwiftUI

struct CollectionHeader: View {
    var body: some View {
        HStack {
            Text("Collection")
                .font(.system(size: 34, weight: .bold))
                .padding(.bottom, 20)

            Spacer()

            Button {
            } label: {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.black)
                    .padding(14)
                    .background(.white)
                    .clipShape(Circle())
            }
            .accessibilityLabel("Search collection")

            Button {
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(.black)
                    .padding(14)
                    .background(.white)
                    .clipShape(Circle())
            }
            .accessibilityLabel("Filter collection")
        }
        .padding()
    }
}
