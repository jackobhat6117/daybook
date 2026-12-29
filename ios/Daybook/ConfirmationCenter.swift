import Observation
import SwiftUI

struct ProposedChange: Identifiable {
    let id = UUID()
    let heading: String
    let title: String
    let time: String?
    let destination: String
}

/// Holds a write until the user answers. The model can propose a change but cannot make one.
@MainActor
@Observable
final class ConfirmationCenter {
    private(set) var pending: ProposedChange?
    @ObservationIgnored private var answer: CheckedContinuation<Bool, Never>?

    func confirm(_ change: ProposedChange) async throws -> Bool {
        guard pending == nil else { throw ToolError.busy }
        return await withCheckedContinuation { continuation in
            answer = continuation
            pending = change
        }
    }

    func resolve(_ approved: Bool) {
        pending = nil
        answer?.resume(returning: approved)
        answer = nil
    }
}

struct ConfirmationSheet: View {
    let change: ProposedChange
    let resolve: (Bool) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(change.title).font(.headline)
                    // Full contrast: this is what the user approves.
                    if let time = change.time { LabeledContent("When") { Text(time).foregroundStyle(.primary) } }
                    LabeledContent("Saved to") { Text(change.destination).foregroundStyle(.primary) }
                } footer: {
                    Text("Your AI suggested this. Nothing is saved until you add it.")
                }
            }
            .navigationTitle(change.heading)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Don't add", role: .cancel) { resolve(false) }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { resolve(true) }
                }
            }
        }
        .presentationDetents([.medium, .large])
        // Opaque, so the chat behind never shows through what the user is about to approve.
        .presentationBackground(Color(.systemGroupedBackground))
    }
}
