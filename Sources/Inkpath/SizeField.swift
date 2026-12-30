import SwiftUI

/// The diagonal of a display, for when it tells the wrong one.
struct SizeField: View {
    let display: Displays.Connected
    @Environment(Journal.self) private var journal
    @State private var inches: Double?

    var body: some View {
        HStack(spacing: 6) {
            TextField("Diagonal", value: $inches, format: .number.precision(.fractionLength(0...1)), prompt: Text("Size"))
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 60)
                .onSubmit(save)
                .accessibilityLabel("Diagonal of \(display.name) in inches")
            Text("inches").foregroundStyle(.secondary)
        }
        .onChange(of: display.inches, initial: true) { inches = display.inches }
        .onDisappear(perform: save)
    }

    /// An empty field means the display knows best.
    private func save() {
        guard inches.map({ abs($0 - display.inches) >= 0.05 }) ?? true else { return }
        journal.setSize(inches, of: display.id)
        inches = journal.displays.connected.first { $0.id == display.id }?.inches
    }
}

/// Asked once, when a display can't be as big as it says.
struct SizeQuestion: View {
    @Environment(Journal.self) private var journal
    @State private var inches: Double?

    var body: some View {
        if let display = journal.displays.connected.first(where: \.needsSize) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("How big is \(display.name)?").fontWeight(.medium)
                    Text(display.inches < 1 ? "It doesn't say, and your distances depend on it." : "It says \(display.inches.formatted(.number.precision(.fractionLength(0...1)))) inches. That's often wrong, and your distances depend on it.")
                        .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 20)
                TextField("Diagonal", value: $inches, format: .number.precision(.fractionLength(0...1)), prompt: Text("Size"))
                    .labelsHidden().multilineTextAlignment(.trailing).frame(width: 56).onSubmit { save(display) }
                    .accessibilityLabel("Diagonal in inches")
                Text("inches").foregroundStyle(.secondary)
                Button("Skip") { journal.setSize(nil, of: display.id); inches = nil }
                Button("Save") { save(display) }.buttonStyle(.borderedProminent).disabled(inches == nil)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: 620)
            .glassEffect(.regular, in: .rect(cornerRadius: 18))
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
    }

    private func save(_ display: Displays.Connected) {
        guard let inches else { return }
        journal.setSize(inches, of: display.id)
        self.inches = nil
    }
}
