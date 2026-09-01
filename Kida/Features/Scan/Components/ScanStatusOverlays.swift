import SwiftUI

/// Shows the camera is ready before the user taps an object. It is intentionally
/// non-interactive so the AR tap gesture underneath still receives the touch.
struct ScanReadyOverlay: View {
    var body: some View {
        ZStack {
            ScanFocusFrame(
                color: .white.opacity(0.86),
                shadowColor: .black.opacity(0.35),
                lineWidth: 3
            )
            .frame(width: 156, height: 156)

            VStack {
                Spacer()

                ScanStatusPill(
                    icon: "viewfinder",
                    title: "Center object",
                    subtitle: "Tap to scan"
                )
                .padding(.bottom, 22)
            }
            .padding(.horizontal, 16)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("scan.readyOverlay")
        .allowsHitTesting(false)
    }
}

/// Shown while `ScanViewModel` is running SAM segmentation on the tapped
/// object. Its visible duration is whatever segmentation actually takes -
/// there's no fixed timer behind it anymore.
struct ScanningOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false
    @State private var sweep = false

    var body: some View {
        ZStack {
            VStack(spacing: 20) {
                ZStack {
                    ScanFocusFrame(
                        color: Color.cyan.opacity(0.72),
                        shadowColor: Color.cyan.opacity(0.75),
                        lineWidth: 6
                    )
                    .frame(width: 166, height: 166)
                    .blur(radius: 0.3)
                    .scaleEffect(pulse ? 1.04 : 0.98)
                    .opacity(pulse ? 0.65 : 0.95)

                    ScanFocusFrame(
                        color: .white.opacity(0.96),
                        shadowColor: .black.opacity(0.28),
                        lineWidth: 3
                    )
                    .frame(width: 154, height: 154)

                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(
                            Color.white.opacity(0.82),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [8, 9])
                        )
                        .frame(width: 46, height: 46)
                        .shadow(color: .cyan.opacity(0.45), radius: 10)

                    if !reduceMotion {
                        ScanSweepLine()
                            .frame(width: 142, height: 142)
                            .offset(y: sweep ? 48 : -48)
                    }
                }
                .frame(width: 180, height: 180)

                ScanStatusPill(
                    icon: "sparkles",
                    title: "Scanning object",
                    subtitle: "Hold steady"
                )
                .scaleEffect(pulse ? 1.02 : 1)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("scan.scanningOverlay")
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            pulse = false
            sweep = false

            // IMPORTANT: don't start the repeatForever animations synchronously
            // inside onAppear. onAppear fires while SwiftUI is still inside the
            // transaction created by this view's own `.transition(.opacity)`
            // insertion. If withAnimation(...repeatForever...) runs in that same
            // transaction, the repeating animation gets scoped to the transition's
            // transaction and is torn down as soon as that transaction finishes -
            // which is why the sweep line only went down once instead of
            // bouncing back and forth forever.
            //
            // Deferring to the next run loop tick lets the insertion transition
            // commit first, so these animations start in their own transaction
            // and loop indefinitely as intended.
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    pulse = true
                }
                withAnimation(.easeInOut(duration: 0.95).repeatForever(autoreverses: true)) {
                    sweep = true
                }
            }
        }
        .onDisappear {
            // Reset so re-appearing starts clean rather than mid-cycle.
            pulse = false
            sweep = false
        }
    }
}

private struct ScanSweepLine: View {
    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [
                        Color.cyan.opacity(0),
                        Color.cyan.opacity(0.95),
                        Color.white.opacity(0.92),
                        Color.cyan.opacity(0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: 3)
            .shadow(color: .cyan.opacity(0.75), radius: 12)
            .mask(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct ScanStatusPill: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 32, height: 32)
                .background(Circle().fill(Color.white.opacity(0.18)))

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(subtitle)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(1)
            }
        }
        .foregroundStyle(.white)
        .padding(.vertical, 10)
        .padding(.leading, 10)
        .padding(.trailing, 16)
        .frame(maxWidth: 260, alignment: .leading)
        .background(Capsule().fill(Color.black.opacity(0.2)))
        .glassEffect(.regular.tint(Color.white.opacity(0.10)), in: .capsule)
        .shadow(color: .black.opacity(0.22), radius: 16, y: 8)
    }
}

private struct ScanFocusFrame: View {
    let color: Color
    let shadowColor: Color
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            ScanCornerShape(corner: .topLeading)
                .stroke(style: stroke)
                .frame(width: 42, height: 42)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            ScanCornerShape(corner: .topTrailing)
                .stroke(style: stroke)
                .frame(width: 42, height: 42)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)

            ScanCornerShape(corner: .bottomLeading)
                .stroke(style: stroke)
                .frame(width: 42, height: 42)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)

            ScanCornerShape(corner: .bottomTrailing)
                .stroke(style: stroke)
                .frame(width: 42, height: 42)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .foregroundStyle(color)
        .shadow(color: shadowColor, radius: 8, y: 2)
    }

    private var stroke: StrokeStyle {
        StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
    }
}

private struct ScanCornerShape: Shape {
    enum Corner {
        case topLeading
        case topTrailing
        case bottomLeading
        case bottomTrailing
    }

    let corner: Corner

    func path(in rect: CGRect) -> Path {
        var path = Path()

        switch corner {
        case .topLeading:
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        case .topTrailing:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        case .bottomLeading:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        case .bottomTrailing:
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        }

        return path
    }
}
