import XCTest
@testable import PowerMode

final class IPCEventTests: XCTestCase {
    func testParseEditEvent() {
        let json = """
        {"event":"edit","tool":"Edit","file_path":"main.swift","timestamp":1234567890}
        """
        let event = IPCEvent.parse(json)
        XCTAssertEqual(event.type, .edit)
        XCTAssertEqual(event.tool, "Edit")
        XCTAssertEqual(event.filePath, "main.swift")
        XCTAssertEqual(event.timestamp, 1234567890)
    }

    func testParseBashEvent() {
        let json = """
        {"event":"bash","tool":"Bash","file_path":"","timestamp":1000}
        """
        let event = IPCEvent.parse(json)
        XCTAssertEqual(event.type, .bash)
        XCTAssertEqual(event.tool, "Bash")
    }

    func testParsePromptEvent() {
        let json = """
        {"event":"prompt","tool":"","file_path":"","timestamp":2000}
        """
        let event = IPCEvent.parse(json)
        XCTAssertEqual(event.type, .prompt)
    }

    func testParseStopEvent() {
        let json = """
        {"event":"stop","tool":"","file_path":"","timestamp":3000}
        """
        let event = IPCEvent.parse(json)
        XCTAssertEqual(event.type, .stop)
    }

    func testParsePresetEvent() {
        let json = """
        {"event":"preset","preset":"explosion","tool":"","file_path":"","timestamp":4000}
        """
        let event = IPCEvent.parse(json)
        XCTAssertEqual(event.type, .preset)
        XCTAssertEqual(event.preset, "explosion")
    }

    func testParseUnknownEvent() {
        let json = """
        {"event":"something_else","tool":"","file_path":"","timestamp":0}
        """
        let event = IPCEvent.parse(json)
        XCTAssertEqual(event.type, .unknown)
    }

    func testParseInvalidJSON() {
        let event = IPCEvent.parse("not valid json")
        XCTAssertEqual(event.type, .unknown)
    }

    func testParseEmptyString() {
        let event = IPCEvent.parse("")
        XCTAssertEqual(event.type, .unknown)
    }

    func testParseMissingFields() {
        let json = """
        {"event":"edit"}
        """
        let event = IPCEvent.parse(json)
        XCTAssertEqual(event.type, .edit)
        XCTAssertEqual(event.tool, "")
        XCTAssertEqual(event.filePath, "")
    }
}
