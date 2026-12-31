import Foundation
import Testing
@testable import Inkpath

@Test func aCopyInTheInstallerIsNotInstalled() {
    for (path, isReadOnly, isInInstaller) in [
        ("/Applications/Inkpath.app", false, false),
        ("/Users/someone/Applications/Inkpath.app", false, false),
        ("/Volumes/Inkpath/Inkpath.app", true, true),
        ("/Volumes/My Disk/Applications/Inkpath.app", false, false),
        ("/private/var/folders/xy/T/AppTranslocation/0-1/d/Inkpath.app", true, true),
    ] {
        #expect(Installer.holds(URL(filePath: path), isReadOnly: isReadOnly) == isInInstaller, "\(path)")
    }
}
