//
//  ScanView.swift
//  kida
//
//  Created by Dzikry Aji Santoso on 03/07/26.
//

import SwiftUI
import SwiftData
import UIKit

struct ScanView: View {
    @ObservedObject var scanViewModel: ScanViewModel
    @Environment(\.modelContext) private var modelContext

    @State private var showSaveConfirmation = false
    @State private var showCloseConfirmation = false
    @State private var messageText = ""
    @State private var isListening = false
    @State private var isSavingToCollection = false
    @State private var speech = SpeechRecognitionService()
    @State private var sentMessageTrail = ScanMessageTrailState()

    @FocusState private var isTyping: Bool

    var isFullScreenMode: Bool {
        scanViewModel.isScanning || scanViewModel.hasPlacedCharacter
    }

    private var hasPlacedObject: Bool {
        scanViewModel.hasPlacedCharacter
    }

    private var shouldShowReadyOverlay: Bool {
        !scanViewModel.isScanning
            && !hasPlacedObject
            && !showSaveConfirmation
            && !showCloseConfirmation
    }

    private var canSend: Bool {
        !scanViewModel.isUnderstandingObject
            && !scanViewModel.isReplying
            && !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var collectionItemName: String {
        scanViewModel.collectionItemName
    }

    private var collectionItemImage: Image {
        if let data = scanViewModel.capturedStickerImageData ?? scanViewModel.capturedImageData,
           let image = UIImage(data: data) {
            return Image(uiImage: image)
        }

        return Image(systemName: "camera.viewfinder")
    }

    /// Sends `text` to the AI (reply → bubble + expression + voice) and clears the field.
    private func sendText(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              !scanViewModel.isUnderstandingObject,
              !scanViewModel.isReplying
        else { return }

        appendSentMessage(trimmed)
        scanViewModel.sendMessage(trimmed)
        messageText = ""
        isTyping = false
    }

    private func send() { sendText(messageText) }

    private func saveCurrentObjectToCollection() {
        guard !isSavingToCollection else { return }

        isSavingToCollection = true

        Task { @MainActor in
            let repository = SwiftDataScannedItemRepository(modelContext: modelContext)

            do {
                try await scanViewModel.saveCurrentObject(in: repository)

                withAnimation(
                    .spring(response: 0.35, dampingFraction: 0.85)
                ) {
                    showSaveConfirmation = false
                }

                scanViewModel.removePlacedObject()
            } catch {
                print("Failed to save scanned item: \(error)")
            }

            isSavingToCollection = false
        }
    }

    private func appendSentMessage(_ text: String) {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            sentMessageTrail.append(text)
        }
    }

    /// Mic → live speech-to-text into the field; the final transcript auto-sends.
    private func startListening() {
        isTyping = false
        messageText = ""
        isListening = true
        speech.startListening(
            onTranscript: { messageText = $0 },
            onFinish: { final in isListening = false; sendText(final) },
            onError: { _ in isListening = false }
        )
    }

    private func stopListening() {
        speech.stopListening(sendFinalTranscript: true)
        isListening = false
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ScanCameraViewport(
                    scanViewModel: scanViewModel,
                    showsReadyOverlay: shouldShowReadyOverlay,
                    isFullScreenMode: isFullScreenMode
                )

                ScanConfirmationLayer(
                    showsSave: showSaveConfirmation,
                    showsClose: showCloseConfirmation,
                    itemName: collectionItemName,
                    itemImage: collectionItemImage,
                    isSaving: isSavingToCollection,
                    onSave: saveCurrentObjectToCollection,
                    onDismissSave: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            showSaveConfirmation = false
                        }
                    },
                    onRemove: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            showCloseConfirmation = false
                        }
                        scanViewModel.removePlacedObject()
                    },
                    onDismissClose: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            showCloseConfirmation = false
                        }
                    }
                )

                if hasPlacedObject {
                    ScanMessageComposer(
                        trail: sentMessageTrail,
                        messageText: $messageText,
                        isListening: $isListening,
                        isTyping: $isTyping,
                        isBusy: scanViewModel.isUnderstandingObject || scanViewModel.isReplying,
                        canSend: canSend,
                        onSend: send,
                        onAction: {
                            if isListening {
                                stopListening()
                            } else if canSend {
                                send()
                            } else if isTyping {
                                isTyping.toggle()
                            } else {
                                startListening()
                            }
                        }
                    )
                }

                if scanViewModel.isScanning {
                    ScanningOverlay()
                        .transition(.opacity)
                }
            }
            .toolbar {
                ScanActionToolbar(
                    showsActions: hasPlacedObject,
                    isDisabled: showCloseConfirmation || showSaveConfirmation,
                    onClose: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            showCloseConfirmation = true
                        }
                    },
                    onSave: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            showSaveConfirmation = true
                        }
                    }
                )
            }
            .onChange(of: hasPlacedObject) { _, hasObject in
                if !hasObject {
                    sentMessageTrail.clear()
                }
            }
        }
    }
}

#Preview {
    let viewModel = ScanViewModel(dependencies: .preview)

    ScanView(scanViewModel: viewModel)
}
