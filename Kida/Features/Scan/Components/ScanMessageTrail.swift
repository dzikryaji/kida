import SwiftUI

struct ScanMessageBubbleModel: Identifiable, Equatable {
    let id = UUID()
    let text: String
}
struct ScanMessageTrailState: Equatable {
    private(set) var messages: [ScanMessageBubbleModel] = []

    mutating func append(_ text: String) {
        messages.append(ScanMessageBubbleModel(text: text))
        if messages.count > 3 {
            messages.removeFirst(messages.count - 3)
        }
    }

    mutating func clear() { messages.removeAll() }

    func opacity(at index: Int) -> Double {
        let age = messages.count - 1 - index
        switch age {
        case 0: return 1
        case 1: return 0.78
        default: return 0.48
        }
    }

    func maxWidthFraction(at index: Int) -> CGFloat {
        messages.count - 1 - index == 0 ? 0.7 : 0.78
    }
}

struct ScanMessageTrailView: View {
    let trail: ScanMessageTrailState

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            ForEach(Array(trail.messages.enumerated()), id: \.element.id) { index, message in
                ScanMessageBubble(
                    text: message.text,
                    opacity: trail.opacity(at: index),
                    maxWidthFraction: trail.maxWidthFraction(at: index)
                )
                .transition(
                    .asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .move(edge: .top).combined(with: .opacity)
                    )
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .animation(.spring(response: 0.34, dampingFraction: 0.86), value: trail.messages)
    }

}

private struct ScanMessageBubble: View {
    let text: String
    let opacity: Double
    let maxWidthFraction: CGFloat

    private var bubbleHeight: CGFloat {
        text.count > 34 ? 72 : 54
    }

    var body: some View {
        GeometryReader { proxy in
            HStack {
                Spacer(minLength: 44)

                Text(text)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.88)
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 20)
                    .frame(maxWidth: proxy.size.width * maxWidthFraction)
                    .background {
                        ScanMessageBubbleShape()
                            .fill(Color(red: 0.62, green: 0.42, blue: 0.95).opacity(0.16))
                    }
                    .glassEffect(
                        .regular.tint(Color(red: 0.66, green: 0.42, blue: 1.0).opacity(0.24)),
                        in: ScanMessageBubbleShape()
                    )
                    .shadow(color: Color.white.opacity(0.14), radius: 7, y: -2)
                    .shadow(color: Color.black.opacity(0.18), radius: 12, y: 6)
                    .opacity(opacity)
            }
        }
        .frame(height: bubbleHeight)
    }
}

private struct ScanMessageBubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let tailWidth: CGFloat = min(17, rect.width * 0.12)
        let tailHeight: CGFloat = 13
        let cornerRadius: CGFloat = min(18, rect.height * 0.38)
        let bubbleRect = CGRect(
            x: rect.minX,
            y: rect.minY,
            width: rect.width,
            height: rect.height - tailHeight
        )
        let radius = min(
            cornerRadius,
            bubbleRect.width / 2,
            bubbleRect.height / 2
        )
        let tailMidX = min(
            max(bubbleRect.maxX - 34, bubbleRect.minX + radius + tailWidth),
            bubbleRect.maxX - radius - tailWidth / 2
        )
        let tailStartX = tailMidX - tailWidth / 2
        let tailEndX = tailMidX + tailWidth / 2

        var path = Path()
        path.move(to: CGPoint(x: bubbleRect.minX + radius, y: bubbleRect.minY))
        path.addLine(to: CGPoint(x: bubbleRect.maxX - radius, y: bubbleRect.minY))
        path.addQuadCurve(
            to: CGPoint(x: bubbleRect.maxX, y: bubbleRect.minY + radius),
            control: CGPoint(x: bubbleRect.maxX, y: bubbleRect.minY)
        )
        path.addLine(to: CGPoint(x: bubbleRect.maxX, y: bubbleRect.maxY - radius))
        path.addQuadCurve(
            to: CGPoint(x: bubbleRect.maxX - radius, y: bubbleRect.maxY),
            control: CGPoint(x: bubbleRect.maxX, y: bubbleRect.maxY)
        )
        path.addLine(to: CGPoint(x: tailEndX, y: bubbleRect.maxY))
        path.addLine(to: CGPoint(x: tailMidX + 3, y: rect.maxY))
        path.addLine(to: CGPoint(x: tailStartX, y: bubbleRect.maxY))
        path.addLine(to: CGPoint(x: bubbleRect.minX + radius, y: bubbleRect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: bubbleRect.minX, y: bubbleRect.maxY - radius),
            control: CGPoint(x: bubbleRect.minX, y: bubbleRect.maxY)
        )
        path.addLine(to: CGPoint(x: bubbleRect.minX, y: bubbleRect.minY + radius))
        path.addQuadCurve(
            to: CGPoint(x: bubbleRect.minX + radius, y: bubbleRect.minY),
            control: CGPoint(x: bubbleRect.minX, y: bubbleRect.minY)
        )
        path.closeSubpath()

        return path
    }
}

