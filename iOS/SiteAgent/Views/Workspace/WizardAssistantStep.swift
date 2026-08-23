import SwiftUI

struct WizardAssistantStep: View {
    @ObservedObject var coordinator: ConnectWebsiteWizardCoordinator
    @EnvironmentObject var engine: AgentEngine

    private struct ProviderOption: Identifiable {
        let id: String
        let title: LocalizedStringResource
        let subtitle: LocalizedStringResource
    }

    private var providers: [ProviderOption] {
        var rows: [ProviderOption] = [
            ProviderOption(id: "openrouter-free", title: "OpenRouter Free", subtitle: "Uses an OpenRouter API key"),
            ProviderOption(id: "anthropic", title: "Claude", subtitle: "Uses an Anthropic API key"),
            ProviderOption(id: "openai", title: "OpenAI Platform", subtitle: "Uses an OpenAI Platform API key"),
            ProviderOption(id: "gemini", title: "Gemini", subtitle: "Configure later in Workspace"),
        ]
        #if UNSUPPORTED_PROVIDER_AUTH
        rows.insert(
            ProviderOption(id: "copilot", title: "GitHub Copilot", subtitle: "Internal build only"),
            at: 0
        )
        #endif
        #if APPLE_FM
        if AppleModels.onDeviceAvailable {
            rows.append(ProviderOption(id: "ondevice", title: "On-device", subtitle: "Runs privately on this device"))
        }
        #endif
        let availableIDs = Set(engine.availableProviders.map(\.id))
        return rows.filter { availableIDs.contains($0.id) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Choose AI")
                .font(.title2.bold())
            Text("Pick an assistant. You can add its API key from Workspace after setup.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 0) {
                ForEach(Array(providers.enumerated()), id: \.element.id) { index, item in
                    if index > 0 { Divider() }
                    let locked = !IAPManager.shared.isPro && AgentEngine.proOnlyProviderIDs.contains(item.id)
                    Button {
                        Haptics.tap()
                        guard !locked else { return }
                        coordinator.selectedProviderID = item.id
                        if let provider = engine.availableProviders.first(where: { $0.id == item.id }) {
                            coordinator.selectedModelID = provider.defaultModel
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.headline)
                                    .foregroundStyle(Theme.t1)
                                Text(item.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if locked {
                                Image(systemName: "lock.fill").foregroundStyle(.yellow)
                            } else if coordinator.selectedProviderID == item.id {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.brand)
                            }
                        }
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .disabled(locked)
                    .accessibilityAddTraits(coordinator.selectedProviderID == item.id ? .isSelected : [])
                }
            }
            .padding(.horizontal, 14)
            .commandCard()

            Text("Add the selected provider’s API key from Workspace → Assistant after finishing.")
                .font(.caption)
                .foregroundStyle(.secondary)

            if case .message(let text) = coordinator.issue {
                Text(text).font(.footnote).foregroundStyle(.red)
            } else if case .duplicateWorkspace = coordinator.issue {
                VStack(alignment: .leading, spacing: 10) {
                    Text(coordinator.issue?.text ?? "")
                        .font(.footnote.weight(.semibold))
                    SettingsButton("Open Existing Workspace", systemImage: "arrow.right.circle", kind: .primary) {
                        coordinator.openExistingDuplicate(engine: engine)
                    }
                }
            }

            let selectedProvider = engine.availableProviders.first { $0.id == coordinator.selectedProviderID }
            let models = selectedProvider.map(engine.availableModels(for:)) ?? []
            if !models.isEmpty {
                DisclosureGroup("Model") {
                    Picker("Model", selection: Binding(
                        get: { coordinator.selectedModelID ?? selectedProvider?.defaultModel ?? "" },
                        set: { coordinator.selectedModelID = $0 }
                    )) {
                        ForEach(models, id: \.self) { model in
                            Text(model).tag(model)
                        }
                    }
                    .pickerStyle(.inline)
                }
                .font(.subheadline.weight(.semibold))
            }
        }
    }
}
