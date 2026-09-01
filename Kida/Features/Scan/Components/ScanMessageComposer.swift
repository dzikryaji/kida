import SwiftUI

struct ScanMessageComposer: View {
    let trail: ScanMessageTrailState
    @Binding var messageText: String
    @Binding var isListening: Bool
    let isTyping: FocusState<Bool>.Binding
    let isBusy: Bool
    let canSend: Bool
    let onSend: () -> Void
    let onAction: () -> Void

    var body: some View {
        VStack {
            Spacer()
        
            VStack(spacing: 12) {
                ScanMessageTrailView(trail: trail)
                    .padding(.horizontal, 22)
                    .allowsHitTesting(false)
        
                HStack(spacing: 8) {
                    TextField("Text me", text: $messageText)
                        .focused(isTyping)
                        .accessibilityIdentifier("scan.messageField")
                        .textFieldStyle(.plain)
                        .disabled(isBusy)
                        .submitLabel(.send)
                        .onSubmit(onSend)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .glassEffect(
                            .regular.tint(Color.white.opacity(0.10)).interactive(),
                            in: .capsule
                        )
        
                    Button(action: onAction) {
                        if isListening {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 16, weight: .bold))
                                .frame(width: 36, height: 36)
                        } else if canSend {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 16, weight: .bold))
                                .frame(width: 36, height: 36)
                        } else if isTyping.wrappedValue {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .medium))
                                .frame(width: 36, height: 36)
                        } else {
                            Image(systemName: "microphone.fill")
                                .font(.system(size: 16, weight: .medium))
                                .frame(width: 36, height: 36)
                        }
                    }
                    .accessibilityIdentifier("scan.messageAction")
                    .accessibilityLabel(isListening ? "Stop listening" : canSend ? "Send message" : isTyping.wrappedValue ? "Cancel typing" : "Start listening")
                    .foregroundStyle(isListening ? Color.red : Color(.systemGray))
                    .disabled(isBusy)
                    .padding(2)
                    .transition(.scale.combined(with: .opacity))
                    .glassEffect(.regular.tint(Color.white.opacity(0.10)).interactive(), in: .capsule)
        
                }
                .padding(.trailing, isTyping.wrappedValue ? 6 : 6)
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 12)
            .animation(.easeInOut(duration: 0.2), value: isTyping.wrappedValue)
        }
        .transition(.opacity)
    }
}
