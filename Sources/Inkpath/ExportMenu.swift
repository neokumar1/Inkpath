import InkpathPrint
import SwiftUI
import UniformTypeIdentifiers

struct ExportMenu: View {
    let page: Print
    let name: String
    @State private var problem: String?
    /// Nil saves the print as it looks now.
    @State private var isDark: Bool?
    private var dark: Bool { isDark ?? page.isDark }

    var body: some View {
        Menu {
            Button("PNG Picture…") { save(.png) }.keyboardShortcut("e")
            Button("PDF for Printing…") { save(.pdf) }
            Button("SVG for Editors and Plotters…") { save(.svg) }
            Button("Copy Picture", action: copy).keyboardShortcut("c", modifiers: [.command, .shift])
            Divider()
            if page.style != .night {
                Picker("Paper", selection: Binding { dark } set: { isDark = $0 }) {
                    Text("Light Paper").tag(false)
                    Text("Dark Paper").tag(true)
                }
                .pickerStyle(.inline)
                .labelsHidden()
                Divider()
            }
            ShareLink(item: Shared(page: page, isDark: dark, name: name), preview: SharePreview(page.captions.left))
        } label: {
            Label("Export", systemImage: "square.and.arrow.up")
        }
        .menuIndicator(.hidden)
        .help("Save, copy or share this print")
        .onChange(of: page.isDark) { isDark = nil }
        .alert("That didn't work", isPresented: .constant(problem != nil)) { Button("OK") { problem = nil } } message: { Text(problem ?? "") }
    }

    private func copy() {
        let page = page, dark = dark
        Task { do { try await Inkpath.copy(page, isDark: dark) } catch { problem = error.localizedDescription } }
    }

    private func save(_ format: Print.Format) {
        let page = page, dark = dark
        Task { problem = await Inkpath.save("Inkpath \(name)", as: format.type) { try page.on(isDark: dark).data(as: format) } }
    }
}

/// Draws in the background, and replaces what was copied before only once there's something new.
func copy(_ page: Print, isDark: Bool, to pasteboard: NSPasteboard = .general) async throws {
    let picture = try await Task.detached { try page.on(isDark: isDark).data(as: .png) }.value
    pasteboard.clearContents()
    pasteboard.setData(picture, forType: .png)
}

/// Asks where to, and draws and writes in the background. Gives back what went wrong.
func save(_ name: String, as type: UTType, _ make: @escaping @Sendable () throws -> Data) async -> String? {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [type]
    panel.nameFieldStringValue = name
    panel.canCreateDirectories = true
    guard panel.runModal() == .OK, let url = panel.url else { return nil }
    do { try await Task.detached { try make().write(to: url, options: .atomic) }.value } catch { return error.localizedDescription }
    return nil
}

/// Drawn only once someone chose where to share it.
nonisolated struct Shared: Transferable {
    let page: Print
    let isDark: Bool
    let name: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { try $0.page.on(isDark: $0.isDark).data(as: .png) }.suggestedFileName { "Inkpath \($0.name).png" }
    }
}
