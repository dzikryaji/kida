//
//  CloudAIConsentView.swift
//  Kida
//

import SwiftUI

/// The disclosure-and-permission sheet App Store guideline 5.1.1(i) requires: it names the
/// data, names every third party that receives it, and takes an explicit answer before any
/// of it leaves the device.
///
/// Two modes share one layout so the wording can never drift apart between the first-run
/// prompt and the place a parent goes to change their mind:
/// - `.firstRun` — blocks the first scan, Allow / Not Now.
/// - `.settings` — a toggle a parent can flip later.
struct CloudAIConsentView: View {
    enum Mode {
        case firstRun
        case settings
    }

    var mode: Mode
    /// Called with the parent's answer. In `.settings` mode it fires on every toggle flip.
    var onDecision: (Bool) -> Void
    var onDismiss: () -> Void

    @State private var isAllowed = CloudAIConsent.isAllowed

    private let ink = Color(red: 0x22 / 255, green: 0x0F / 255, blue: 0x6B / 255)
    private let accent = Color(red: 0.48, green: 0.40, blue: 0.89)
    private let canvas = Color(red: 0.93, green: 0.92, blue: 0.98)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    recipientList
                    notCollected
                    if mode == .settings {
                        settingsToggle
                    }
                    policyLink
                    reassurance
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 28)
            }
            .background(canvas.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                if mode == .firstRun {
                    firstRunButtons
                }
            }
            .toolbar {
                if mode == .settings {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done", action: onDismiss)
                    }
                }
            }
            .navigationTitle(mode == .settings ? "AI & Privacy" : "")
            .navigationBarTitleDisplayMode(.inline)
        }
        // A parent must make a deliberate choice, so the first-run sheet can't be
        // swipe-dismissed into a state where scanning silently stays blocked.
        .interactiveDismissDisabled(mode == .firstRun)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Before Kida can talk")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(ink)

            Text("To give an object a personality and a voice, Kida sends what the camera and microphone pick up to three services outside your device. Here is exactly what goes where.")
                .font(.system(size: 16))
                .foregroundStyle(ink.opacity(0.75))
        }
    }

    private var recipientList: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(CloudAIConsent.recipients) { recipient in
                VStack(alignment: .leading, spacing: 4) {
                    Text(recipient.service)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ink)
                    Text(recipient.receives)
                        .font(.system(size: 15))
                        .foregroundStyle(ink.opacity(0.8))
                    Text(recipient.purpose)
                        .font(.system(size: 13))
                        .foregroundStyle(ink.opacity(0.55))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.white)
                )
            }
        }
    }

    private var notCollected: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("What Kida never sends")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(ink)
            Text("No name, email, birthday, or phone number. No location. No accounts and no advertising. Your saved collection stays on this device — it is never uploaded.")
                .font(.system(size: 15))
                .foregroundStyle(ink.opacity(0.75))
        }
    }

    private var settingsToggle: some View {
        Toggle(isOn: $isAllowed) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Allow AI features")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ink)
                Text("Turn this off and Kida keeps working using only this device.")
                    .font(.system(size: 13))
                    .foregroundStyle(ink.opacity(0.6))
            }
        }
        .tint(accent)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.white)
        )
        .onChange(of: isAllowed) { _, newValue in
            onDecision(newValue)
        }
    }

    @ViewBuilder
    private var policyLink: some View {
        if let url = CloudAIConsent.privacyPolicyURL {
            Link("Read the full Privacy Policy", destination: url)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(accent)
        }
    }

    private var reassurance: some View {
        Text("Kida still works if you say no. Objects come to life using the AI built into your iPhone or iPad, and nothing leaves the device.")
            .font(.system(size: 14))
            .foregroundStyle(ink.opacity(0.65))
    }

    private var firstRunButtons: some View {
        VStack(spacing: 10) {
            Button {
                onDecision(true)
            } label: {
                Text("Allow")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(accent)
            .clipShape(RoundedRectangle(cornerRadius: 14))

            Button {
                onDecision(false)
            } label: {
                Text("Not Now")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
            .tint(accent)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background(.ultraThinMaterial)
    }
}

#Preview("First run") {
    CloudAIConsentView(mode: .firstRun, onDecision: { _ in }, onDismiss: {})
}

#Preview("Settings") {
    CloudAIConsentView(mode: .settings, onDecision: { _ in }, onDismiss: {})
}
