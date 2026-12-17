//
//  HUDTests.swift
//  SpacemanTests
//

import XCTest
@testable import Spaceman

final class HUDTests: XCTestCase {

    private func makeSpace(
        id: String, displayID: String = "d1",
        current: Bool = false, fullScreen: Bool = false
    ) -> Space {
        Space(displayID: displayID, spaceID: id, spaceName: "", spaceNumber: 0,
              spaceLabel: "0", isCurrentSpace: current, isFullScreen: fullScreen)
    }

    // MARK: - targetDisplayID

    func testTargetDisplayID_switchOnSameDisplay() {
        // [1*] [2] [3] → [1] [2] [3*]
        let prev = [
            makeSpace(id: "s1", current: true),
            makeSpace(id: "s2"),
            makeSpace(id: "s3")
        ]
        let curr = [
            makeSpace(id: "s1"),
            makeSpace(id: "s2"),
            makeSpace(id: "s3", current: true)
        ]
        let result = HUDPanel.targetDisplayID(
            spaces: curr, previousSpaces: prev,
            trigger: .spaceSwitch, showHUD: true)
        XCTAssertEqual(result, "d1")
    }

    func testTargetDisplayID_switchOnSecondDisplay() {
        // Display 1: [1] [2*], Display 2: [4*] [5] [6]
        // → Display 2 switches: [4] [5] [6*]
        let prev = [
            makeSpace(id: "s1", displayID: "d1"),
            makeSpace(id: "s2", displayID: "d1", current: true),
            makeSpace(id: "s4", displayID: "d2", current: true),
            makeSpace(id: "s5", displayID: "d2"),
            makeSpace(id: "s6", displayID: "d2")
        ]
        let curr = [
            makeSpace(id: "s1", displayID: "d1"),
            makeSpace(id: "s2", displayID: "d1", current: true),
            makeSpace(id: "s4", displayID: "d2"),
            makeSpace(id: "s5", displayID: "d2"),
            makeSpace(id: "s6", displayID: "d2", current: true)
        ]
        let result = HUDPanel.targetDisplayID(
            spaces: curr, previousSpaces: prev,
            trigger: .spaceSwitch, showHUD: true)
        XCTAssertEqual(result, "d2")
    }

    func testTargetDisplayID_switchFromFullscreen_returnsDisplay() {
        // Leaving a fullscreen space for a regular one → HUD shows
        // [1] [F*] → [1*] [F]
        let prev = [
            makeSpace(id: "s1"),
            makeSpace(id: "f1", current: true, fullScreen: true)
        ]
        let curr = [
            makeSpace(id: "s1", current: true),
            makeSpace(id: "f1", fullScreen: true)
        ]
        let result = HUDPanel.targetDisplayID(
            spaces: curr, previousSpaces: prev,
            trigger: .spaceSwitch, showHUD: true)
        XCTAssertEqual(result, "d1")
    }

    func testTargetDisplayID_fullscreenOnOneDisplay_returnsOtherDisplay() {
        // In the same update, d1 switches to a fullscreen space and d2 has a regular switch
        // Display 1: [1*] [F] → [1] [F*], Display 2: [4*] [5] → [4] [5*]
        let prev = [
            makeSpace(id: "s1", displayID: "d1", current: true),
            makeSpace(id: "f1", displayID: "d1", fullScreen: true),
            makeSpace(id: "s4", displayID: "d2", current: true),
            makeSpace(id: "s5", displayID: "d2")
        ]
        let curr = [
            makeSpace(id: "s1", displayID: "d1"),
            makeSpace(id: "f1", displayID: "d1", current: true, fullScreen: true),
            makeSpace(id: "s4", displayID: "d2"),
            makeSpace(id: "s5", displayID: "d2", current: true)
        ]
        let result = HUDPanel.targetDisplayID(
            spaces: curr, previousSpaces: prev,
            trigger: .spaceSwitch, showHUD: true)
        XCTAssertEqual(result, "d2",
                       "The fullscreen display must be skipped, not end the search")
    }

    func testTargetDisplayID_disabled_returnsNil() {
        let prev = [makeSpace(id: "s1", current: true)]
        let curr = [makeSpace(id: "s1"), makeSpace(id: "s2", current: true)]
        let result = HUDPanel.targetDisplayID(
            spaces: curr, previousSpaces: prev,
            trigger: .spaceSwitch, showHUD: false)
        XCTAssertNil(result)
    }

    func testTargetDisplayID_wrongTrigger_returnsNil() {
        let prev = [makeSpace(id: "s1", current: true)]
        let curr = [makeSpace(id: "s1"), makeSpace(id: "s2", current: true)]
        for trigger: SpaceUpdateTrigger in
            [.topologyChange, .userRefresh, .autoRefresh, .sessionActive] {
            let result = HUDPanel.targetDisplayID(
                spaces: curr, previousSpaces: prev,
                trigger: trigger, showHUD: true)
            XCTAssertNil(result, "Should not show HUD for trigger \(trigger)")
        }
    }

    func testTargetDisplayID_fullscreenSwitch_returnsNil() {
        // Switch to a fullscreen space → no HUD
        let prev = [
            makeSpace(id: "s1", current: true),
            makeSpace(id: "f1", fullScreen: true)
        ]
        let curr = [
            makeSpace(id: "s1"),
            makeSpace(id: "f1", current: true, fullScreen: true)
        ]
        let result = HUDPanel.targetDisplayID(
            spaces: curr, previousSpaces: prev,
            trigger: .spaceSwitch, showHUD: true)
        XCTAssertNil(result)
    }

    func testTargetDisplayID_noChange_returnsNil() {
        // Same state → no HUD (e.g., refresh without actual switch)
        let spaces = [
            makeSpace(id: "s1", current: true),
            makeSpace(id: "s2")
        ]
        let result = HUDPanel.targetDisplayID(
            spaces: spaces, previousSpaces: spaces,
            trigger: .spaceSwitch, showHUD: true)
        XCTAssertNil(result)
    }

    func testTargetDisplayID_emptyPrevious_returnsDisplay() {
        // First update (app launch) — previousSpaces is empty
        let curr = [
            makeSpace(id: "s1", current: true),
            makeSpace(id: "s2")
        ]
        let result = HUDPanel.targetDisplayID(
            spaces: curr, previousSpaces: [],
            trigger: .spaceSwitch, showHUD: true)
        XCTAssertEqual(result, "d1")
    }

    // MARK: - spacesByDisplay

    func testSpacesByDisplay_singleDisplay() {
        let spaces = [
            makeSpace(id: "s1"),
            makeSpace(id: "s2"),
            makeSpace(id: "s3")
        ]
        let groups = HUDPanel.spacesByDisplay(spaces)
        XCTAssertEqual(groups.count, 1)
        XCTAssertEqual(groups[0].count, 3)
    }

    func testSpacesByDisplay_twoDisplays() {
        let spaces = [
            makeSpace(id: "s1", displayID: "d1"),
            makeSpace(id: "s2", displayID: "d1"),
            makeSpace(id: "s3", displayID: "d2"),
            makeSpace(id: "s4", displayID: "d2")
        ]
        let groups = HUDPanel.spacesByDisplay(spaces)
        XCTAssertEqual(groups.count, 2)
        XCTAssertEqual(groups[0].count, 2)
        XCTAssertEqual(groups[1].count, 2)
        XCTAssertEqual(groups[0][0].spaceID, "s1")
        XCTAssertEqual(groups[1][0].spaceID, "s3")
    }

    func testSpacesByDisplay_empty() {
        let groups = HUDPanel.spacesByDisplay([])
        XCTAssertEqual(groups.count, 0)
    }

    func testSpacesByDisplay_singleSpace() {
        let groups = HUDPanel.spacesByDisplay([makeSpace(id: "s1")])
        XCTAssertEqual(groups.count, 1)
        XCTAssertEqual(groups[0].count, 1)
    }

    // MARK: - columnCount

    private func makeGroups(_ counts: [Int]) -> [[Space]] {
        counts.enumerated().map { displayIndex, count in
            (0..<count).map { spaceIndex in
                makeSpace(id: "s\(displayIndex)-\(spaceIndex)", displayID: "d\(displayIndex)")
            }
        }
    }

    func testColumnCount_fewerSpacesThanColumns_capsAtSpaces() {
        // 1 space with 3 columns configured → 1 column, no empty cells
        let result = HUDPanel.columnCount(gridColumns: 3, spacesByDisplay: makeGroups([1]))
        XCTAssertEqual(result, 1)
    }

    func testColumnCount_moreSpacesThanColumns_usesSetting() {
        let result = HUDPanel.columnCount(gridColumns: 3, spacesByDisplay: makeGroups([12]))
        XCTAssertEqual(result, 3)
    }

    func testColumnCount_twoDisplays_largestDisplayDecides() {
        // 3 + 5 spaces with 10 columns → 5 (largest display), not 8 (total)
        let result = HUDPanel.columnCount(gridColumns: 10, spacesByDisplay: makeGroups([3, 5]))
        XCTAssertEqual(result, 5)
    }

    func testColumnCount_noSpaces_returnsOne() {
        let result = HUDPanel.columnCount(gridColumns: 3, spacesByDisplay: [])
        XCTAssertEqual(result, 1)
    }

    func testColumnCount_zeroSetting_returnsOne() {
        let result = HUDPanel.columnCount(gridColumns: 0, spacesByDisplay: makeGroups([4]))
        XCTAssertEqual(result, 1)
    }
}
