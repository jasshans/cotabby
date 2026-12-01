import Foundation
import XCTest
@testable import Ghostype

/// Locks the addresses behind Ghostype's help links. Every "where do I look this up" button —
/// Source, Support and Guide — opens the project's GitHub repository, so the URLs live in one
/// place (`ProjectLinks`) instead of being re-typed in each UI file. The bug-report action is the
/// one exception: it needs the issue tracker because it pre-fills a report form.
final class ProjectLinksTests: XCTestCase {
    func test_repositoryLink_isTheGitHubRepositoryRoot() throws {
        let url = try XCTUnwrap(ProjectLinks.repository)
        XCTAssertEqual(url.absoluteString, "https://github.com/jasshans/cotabby")
        XCTAssertEqual(url.path, "/jasshans/cotabby")
        XCTAssertNil(url.query, "the repository root carries no query string")
    }

    func test_issueLink_isTheRepositoryIssueTracker() throws {
        let url = try XCTUnwrap(ProjectLinks.issues)
        XCTAssertEqual(url.absoluteString, "https://github.com/jasshans/cotabby/issues")
    }

    func test_bothLinks_areHTTPSAddressesOnGitHub() throws {
        for url in [try XCTUnwrap(ProjectLinks.repository), try XCTUnwrap(ProjectLinks.issues)] {
            XCTAssertEqual(url.scheme, "https")
            XCTAssertEqual(url.host, "github.com")
        }
    }
}
