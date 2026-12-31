import AppKit
import InkpathCore
import InkpathPrint
import Testing
@testable import Inkpath

@Test func aCopiedPrintIsASharpPicture() async throws {
    let board = NSPasteboard.withUniqueName()
    defer { board.releaseGlobally() }
    board.setString("before", forType: .string)
    let day = SampleDay.make(moves: 40)
    try await copy(Print(day: day, sheet: day.sheets[0], style: .ink), isDark: true, to: board)
    let picture = try #require(board.data(forType: .png).flatMap { NSBitmapImageRep(data: $0) })
    #expect(picture.pixelsWide == 3600)
    #expect(board.string(forType: .string) == nil)
}
