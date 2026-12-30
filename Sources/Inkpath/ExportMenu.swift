import InkpathPrint
import SwiftUI
import UniformTypeIdentifiers

struct ExportMenu: View {
    let page: Print
    let name: String
    @State private var problem: String?

    var body: some View {
        Menu {
            Button("PNG Picture…") { save(.png) }.keyboardShortcut("e")
            Button("PDF for Printing…") { save(.pdf) }
            Button("SVG for Editors and Plotters…") { save(.svg) }
            Divider()
            ShareLink(item: Shared(page: page, name: name), preview: SharePreview(page.captions.left))
        } label: {
            Label("Export", systemImage: "square.and.arrow.up")
        }
        .menuIndicator(.hidden)
        .help("Save or share this print")
        .alert("The print wasn't saved", isPresented: .constant(problem != nil)) { Button("OK") { problem = nil } } message: { Text(problem ?? "") }
    }

    private func save(_ format: Print.Format) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [format.type]
        panel.nameFieldStringValue = "Inkpath \(name)"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let page = page
        Task {
            do { try await Task.detached { try page.data(as: format).write(to: url, options: .atomic) }.value } catch { problem = error.localizedDescription }
        }
    }
}

/// Drawn only once someone chose where to share it.
nonisolated struct Shared: Transferable {
    let page: Print
    let name: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { try $0.page.data(as: .png) }.suggestedFileName { "Inkpath \($0.name).png" }
    }
}
