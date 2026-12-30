import InkpathCore
import InkpathPrint
import SwiftUI

/// Turns a stamp into a card to send: which shape, and whether it says which Mac it's from.
struct PostcardSheet: View {
    let award: Award
    let units: Units
    @Environment(Journal.self) private var journal
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Setting.postcardShape) private var shape = Postcard.Shape.wide
    @AppStorage(Setting.postcardFrom) private var saysFrom = true
    @State private var stamp: Stamp?
    @State private var picture: CGImage?
    @State private var problem: String?

    private var name: String { "Inkpath \(award.name)" }

    private func card(_ stamp: Stamp) -> Postcard {
        Postcard(stamp, date: journal.album.stamp(award.id)?.date, shape: shape, from: saysFrom ? journal.displays.sender(journal.displays.connected) : [], units: units)
    }

    var body: some View {
        VStack(spacing: 20) {
            // Both shapes get the same room, so the buttons stay where they are.
            ZStack {
                if let picture { Image(decorative: picture, scale: 2).resizable().scaledToFit().clipShape(.rect(cornerRadius: 4)).shadow(color: .black.opacity(0.2), radius: 8, y: 3) }
            }
            .frame(width: 540, height: 400)
            .accessibilityElement()
            .accessibilityLabel("Postcard with the stamp \(award.name)")

            HStack {
                Picker("Shape", selection: $shape) {
                    Text("Landscape").tag(Postcard.Shape.wide)
                    Text("Tall, for Stories").tag(Postcard.Shape.tall)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Spacer()
                Toggle("Say which Mac and display", isOn: $saysFrom)
            }
            HStack {
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if let stamp {
                    ShareLink(item: SharedPostcard(card: card(stamp), name: name), preview: SharePreview(name))
                    Button("Save…") { let card = card(stamp); Task { problem = await save(name, as: .png) { try card.png() } } }.keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(24)
        .frame(width: 588)
        .task(id: "\(shape.rawValue) \(saysFrom)") {
            let award = award, units = units
            if stamp == nil { stamp = await Task.detached { Stamp(award, units: units) }.value }
            guard let stamp else { return }
            let card = card(stamp), made = await Task.detached { card.image(scale: 0.6) }.value
            if !Task.isCancelled { picture = made }
        }
        .alert("The postcard wasn't saved", isPresented: .constant(problem != nil)) { Button("OK") { problem = nil } } message: { Text(problem ?? "") }
    }
}

/// Drawn only once someone chose where to share it.
nonisolated private struct SharedPostcard: Transferable {
    let card: Postcard
    let name: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { try $0.card.png() }.suggestedFileName { "\($0.name).png" }
    }
}

extension Displays {
    /// This Mac and the kinds of its displays. Never their names, because those can hold a person's: "Kim's TV".
    func sender(_ connected: [Connected]) -> [String] {
        connected.filter { !$0.isBuiltIn }.compactMap { Award.named($0.kind.rawValue)?.name }.reduce(into: [Self.mac]) { if !$0.contains($1) { $0.append($1) } }
    }
}
