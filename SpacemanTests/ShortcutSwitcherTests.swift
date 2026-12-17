//
//  ShortcutSwitcherTests.swift
//  SpacemanTests
//
//  Created by René Uittenbogaard on 2026-12-17.
//  Co-author: Claude Code
//

import XCTest
@testable import Spaceman

final class ShortcutSwitcherTests: XCTestCase {

    // MARK: - makeAppleScript

    func testMakeAppleScript_withModifiers_includesUsingClause() {
        let script = ShortcutSwitcher.makeAppleScript(keyCode: 124, modifiers: "control down")
        XCTAssertEqual(
            script,
            "tell application \"System Events\" to key code 124 using {control down}")
    }

    func testMakeAppleScript_withMultipleModifiers_includesAllModifiers() {
        let script = ShortcutSwitcher.makeAppleScript(
            keyCode: 18, modifiers: "control down, option down")
        XCTAssertEqual(
            script,
            "tell application \"System Events\" to key code 18 using {control down, option down}")
    }

    func testMakeAppleScript_withoutModifiers_omitsUsingClause() {
        let script = ShortcutSwitcher.makeAppleScript(keyCode: 123, modifiers: "")
        XCTAssertEqual(script, "tell application \"System Events\" to key code 123")
        XCTAssertFalse(script.contains("using"), "An empty modifier list must not produce 'using {}'")
    }
}
