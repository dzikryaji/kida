import SwiftUI

struct ScanCameraViewport: View {
    @ObservedObject var scanViewModel: ScanViewModel
    let showsReadyOverlay: Bool
    let isFullScreenMode: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ARViewContainer(scanViewModel: scanViewModel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
        
                if showsReadyOverlay {
                    ScanReadyOverlay()
                        .transition(.opacity)
                }
            }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: isFullScreenMode ? 0 : 34,
                        style: .continuous
                    )
                )
                .padding(.horizontal, isFullScreenMode ? 0 : 16)
                .padding(
                    .top,
                    isFullScreenMode ? 0 : geo.safeAreaInsets.top + 64
                )
                .padding(
                    .bottom,
                    isFullScreenMode ? 0 : geo.safeAreaInsets.bottom + 100
                )
        }
        .ignoresSafeArea(.all)
        // Local animation binding: this is the view that actually redraws
        // (frame/cornerRadius/padding) when isFullScreenMode flips, so it
        // needs its own .animation(value:) rather than relying on a
        // modifier attached higher up in ContentView.
        .animation(.easeInOut(duration: 0.3), value: isFullScreenMode)
    }
}
