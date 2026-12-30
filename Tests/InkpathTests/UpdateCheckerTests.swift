import Foundation
import Testing
@testable import Inkpath

private func checked(_ installed: String, _ newest: String, status: Int = 200) async -> UpdateChecker.State {
    let checker = UpdateChecker(installed: installed) { request in
        (Data(#"{"tag_name": "\#(newest)"}"#.utf8), HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
    }
    await checker.check()
    return checker.state
}

@Test func findsNewerVersionsOnly() async {
    #expect(await checked("1.0.0", "v1.0.1") == .available(Version("1.0.1")!))
    #expect(await checked("1.9.0", "v1.10.0") == .available(Version("1.10.0")!))
    #expect(await checked("1.0.0", "v1.0.0") == .current)
    #expect(await checked("1.1.0", "v1.0.9") == .current)
    #expect(await checked("1.0.0", "nightly") == .failed)
    #expect(await checked("1.0.0", "v2.0.0", status: 404) == .failed)
}
