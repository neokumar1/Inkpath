import AppKit

/// Inkpath runs all day, and from the disk image it came in it couldn't: the image would have to stay open.
enum Installer {
    /// Whether this copy is still in its installer. macOS may run it from a hidden place then. A disk that can be written to is somebody's own.
    static func holds(_ app: URL, isReadOnly: Bool? = nil) -> Bool {
        if app.path.contains("/AppTranslocation/") { return true }
        return app.path.hasPrefix("/Volumes/") && isReadOnly ?? ((try? app.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly ?? false)
    }

    /// Says how to install Inkpath, and whether someone wants to use it right there all the same.
    static func asksToStay() -> Bool {
        let alert = NSAlert()
        alert.messageText = "First, move Inkpath to Applications"
        alert.informativeText = "This copy is still in the installer. Drag Inkpath onto the Applications folder there, and then open it from Applications."
        alert.addButton(withTitle: "Quit")
        // Without Esc, because this copy takes over from an installed one that's running.
        alert.addButton(withTitle: "Use It Here")
        NSApp.activate()
        return alert.runModal() == .alertSecondButtonReturn
    }
}
