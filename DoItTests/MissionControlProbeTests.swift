import XCTest
import CoreGraphics
@testable import DoIt

/// Mission Control 판별 (2026-12-15). 실측한 창 목록 모양을 그대로 흉내 낸다
final class MissionControlProbeTests: XCTestCase {
    private let screen = CGSize(width: 1920, height: 1080)

    private func window(owner: String, layer: Int, width: Double, height: Double) -> [String: Any] {
        [kCGWindowOwnerName as String: owner, kCGWindowLayer as String: layer,
         kCGWindowBounds as String: ["X": 0.0, "Y": 0.0, "Width": width, "Height": height]]
    }

    func testNormalDesktopIsNotMissionControl() {
        // 평소 (실측): DoIt 노치(27), 메뉴바(24)만 높은 레이어에 있다
        let list = [window(owner: "DoIt", layer: 27, width: 188, height: 31),
                    window(owner: "Window Server", layer: 24, width: 1920, height: 30)]
        XCTAssertFalse(MissionControlProbe.containsMissionControlWindow(list, screenSize: screen))
    }

    func testMissionControlDockWindowIsDetected() {
        // Mission Control 중 (실측): Dock 전체 화면 창(레이어 20)이 생긴다
        let list = [window(owner: "DoIt", layer: 27, width: 188, height: 31),
                    window(owner: "Dock", layer: 20, width: 1920, height: 1080),
                    window(owner: "WindowManager", layer: 19, width: 1920, height: 1080)]
        XCTAssertTrue(MissionControlProbe.containsMissionControlWindow(list, screenSize: screen))
    }

    func testSmallOrOtherDockWindowsAreIgnored() {
        let list = [window(owner: "Dock", layer: 20, width: 1200, height: 80),   // Dock 막대 크기
                    window(owner: "Dock", layer: 0, width: 1920, height: 1080),  // 다른 레이어
                    window(owner: "Finder", layer: 20, width: 1920, height: 1080)]
        XCTAssertFalse(MissionControlProbe.containsMissionControlWindow(list, screenSize: screen))
    }
}
