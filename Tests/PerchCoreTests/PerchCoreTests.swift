import XCTest
@testable import PerchCore

final class PerchCoreTests: XCTestCase {
    func testClaudeStates() {
        XCTAssertEqual(ClaudeSource.state(status: "waiting", waitingFor: "permission prompt"), .needsYou("permission prompt"))
        XCTAssertEqual(ClaudeSource.state(status: "waiting", waitingFor: "input needed"), .needsYou("input needed"))
        XCTAssertEqual(ClaudeSource.state(status: "busy", waitingFor: nil), .working)
        XCTAssertEqual(ClaudeSource.state(status: nil, waitingFor: nil), .idle)
    }

    func testClaudeLinesSkipInjectedAndSidechain() {
        let rows: [[String: Any]] = [
            ["type": "user", "message": ["content": "<system-reminder>x</system-reminder>"]],
            ["type": "user", "message": ["content": "hello\nthere"]],
            ["type": "assistant", "isSidechain": true, "message": ["content": [["type": "text", "text": "sub"]]]],
            ["type": "assistant", "message": ["content": [["type": "tool_use", "name": "Write", "input": ["file_path": "/a"]]]]],
        ]
        XCTAssertEqual(ClaudeSource.lines(rows), [Line(.you, "hello there"), Line(.tool, "Write: /a")])
    }

    private func row(_ payload: [String: Any]) -> [String: Any] { ["payload": payload] }

    func testCodexWorkingDoneAndStale() {
        let started = [row(["type": "task_started"])]
        XCTAssertEqual(CodexSource.parse(started, quietFor: 1).0, .working)
        XCTAssertEqual(CodexSource.parse(started, quietFor: 3600).0, .idle)
        XCTAssertEqual(CodexSource.parse(started + [row(["type": "task_complete"])], quietFor: 1).0, .idle)
    }

    func testCodexQuestionClearsWhenAnswered() {
        let asked = [row(["type": "task_started"]), row(["type": "function_call", "name": "request_user_input_async"])]
        XCTAssertEqual(CodexSource.parse(asked, quietFor: 1).0, .needsYou("question"))
        let reply = row(["type": "message", "role": "user", "content": [["text": "blue"]]])
        XCTAssertEqual(CodexSource.parse(asked + [reply], quietFor: 1).0, .working)
    }
}
