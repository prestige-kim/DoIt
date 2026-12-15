import XCTest
import CoreGraphics
@testable import DoIt

/// Mission Control 판별 (2026-12-15). 실측한 창 목록 모양을 그대로 흉내 낸다
final class MissionControlProbeTests: XCTestCase {
    private let screen = CGSize(width: 1920, height: 1080)

    private func window(owner: String, layer: Int, width: Double, height: Double, name: String? = nil) -> [String: Any] {
        var w: [String: Any] = [kCGWindowOwnerName as String: owner, kCGWindowLayer as String: layer,
                                kCGWindowBounds as String: ["X": 0.0, "Y": 0.0, "Width": width, "Height": height]]
        if let name { w[kCGWindowName as String] = name }
        return w
    }

    /// Mission Control 중 실측 목록 (Dock 전체 화면 창 + 가림막 + 데스크탑 목록 막대)
    private var missionControlList: [[String: Any]] {
        [window(owner: "DoIt", layer: 27, width: 188, height: 31),
         window(owner: "Dock", layer: 20, width: 1920, height: 1080, name: "Dock"),
         window(owner: "WindowManager", layer: 19, width: 1920, height: 1080, name: "ExposeShieldWindow"),
         window(owner: "WindowManager", layer: 15, width: 190, height: 129),
         window(owner: "WindowManager", layer: 14, width: 1920, height: 202, name: "Spaces Bar")]
    }

    func testNormalDesktopIsNotMissionControl() {
        // 평소 (실측): DoIt 노치(27), 메뉴바(24)만 높은 레이어에 있다
        let list = [window(owner: "DoIt", layer: 27, width: 188, height: 31),
                    window(owner: "Window Server", layer: 24, width: 1920, height: 30)]
        XCTAssertFalse(MissionControlProbe.containsMissionControlWindow(list, screenSize: screen))
    }

    func testMissionControlIsDetected() {
        XCTAssertTrue(MissionControlProbe.containsMissionControlWindow(missionControlList, screenSize: screen))
    }

    func testDockOverlayWithoutSpacesBarIsNotMissionControl() {
        // 1.0.5 문제: 바탕화면 보기 등 Dock 전체 화면 창만 있는 상태를 Mission Control로 보면 노치가 열리지 않는다
        let list = [window(owner: "DoIt", layer: 27, width: 188, height: 31),
                    window(owner: "Dock", layer: 20, width: 1920, height: 1080, name: "Dock"),
                    window(owner: "WindowManager", layer: 19, width: 1920, height: 1080, name: "ExposeShieldWindow")]
        XCTAssertFalse(MissionControlProbe.containsMissionControlWindow(list, screenSize: screen))
    }

    func testUnreadableWindowNamesMeanNotMissionControl() {
        // 창 이름을 읽을 수 없는 환경: 애매하면 열리는 쪽 (Mission Control 아님)
        let list = missionControlList.map { w -> [String: Any] in
            var w = w; w.removeValue(forKey: kCGWindowName as String); return w
        }
        XCTAssertFalse(MissionControlProbe.containsMissionControlWindow(list, screenSize: screen))
    }

    func testSmallOrOtherDockWindowsAreIgnored() {
        let list = [window(owner: "Dock", layer: 20, width: 1200, height: 80),   // Dock 막대 크기
                    window(owner: "Dock", layer: 0, width: 1920, height: 1080),  // 다른 레이어
                    window(owner: "Finder", layer: 20, width: 1920, height: 1080),
                    window(owner: "WindowManager", layer: 14, width: 1920, height: 202, name: "Spaces Bar")]
        XCTAssertFalse(MissionControlProbe.containsMissionControlWindow(list, screenSize: screen))
    }
}
