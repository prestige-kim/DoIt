import CoreGraphics
import Foundation

/// Mission Control(Ctrl+↑)이 열려 있는지 **이벤트가 왔을 때 한 번만** 확인한다 (주기 확인 아님, ARCHITECTURE §5).
///
/// 배경 (2026-12-15 사용자 보고, 화면 녹화로 확인): Mission Control 안에서 패널 창 크기를 바꾸면, 시스템이 예전 모습
/// (펼친 크기의 검은 상자)을 다시 그린 뒤 줄이는 애니메이션을 한 번 더 보여 줘서 노치가 두 번 열렸다 닫히는 것처럼 보인다.
/// 앱의 상태 판단은 한 번 펼치고 한 번 접었다 (로그 확인).
///
/// 판별 근거 (이 맥에서 실측, macOS 27.2). Mission Control이 열려 있을 때만 아래 **두 창이 함께** 화면에 있다:
/// - Dock 프로세스의 화면 전체 크기 창 (레이어 20 = Dock 창 레벨)
/// - WindowManager 프로세스의 위쪽 데스크탑 목록 막대 (창 이름 "Spaces Bar", 화면 너비)
///
/// 2026-12-15 1.0.5 문제: Dock 전체 화면 창만 보고 판별했더니, 새 맥북에서 바탕화면으로 넘어온 상태(사용자 보고)를
/// Mission Control로 잘못 보고 노치를 펼치지 않았다. 추정 원인은 "배경화면을 클릭하면 바탕화면 보기"가 만드는 Dock 창
/// (그 맥북의 창 목록은 미확인). 데스크탑 목록 막대는 Mission Control 화면에만 있으므로 함께 요구한다.
/// 원칙: **애매하면 Mission Control이 아닌 것으로 본다.** 잘못 못 알아채면 노치가 두 번 깜빡일 뿐이지만,
/// 잘못 알아채면 노치가 열리지 않는다. 창 이름을 읽을 수 없는 환경에서도 "아님"이 된다.
enum MissionControlProbe {
    /// 지금 Mission Control이 열려 있는지 (창 목록을 1번 읽음)
    static func isActive(screenSize: CGSize) -> Bool {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return false }
        return containsMissionControlWindow(list, screenSize: screenSize)
    }

    /// 창 목록에 Mission Control용 Dock 전체 화면 창이 있는지 (테스트용으로 분리한 순수 함수)
    static func containsMissionControlWindow(_ windows: [[String: Any]], screenSize: CGSize) -> Bool {
        let dockLevel = Int(CGWindowLevelForKey(.dockWindow))
        func coversWidth(_ w: [String: Any]) -> (width: Double, height: Double)? {
            guard let bounds = w[kCGWindowBounds as String] as? [String: Any],
                  let width = (bounds["Width"] as? NSNumber)?.doubleValue,
                  let height = (bounds["Height"] as? NSNumber)?.doubleValue,
                  width >= screenSize.width - 1 else { return nil }
            return (width, height)
        }
        let hasDockOverlay = windows.contains { w in
            guard (w[kCGWindowOwnerName as String] as? String) == "Dock",
                  (w[kCGWindowLayer as String] as? Int) == dockLevel,
                  let size = coversWidth(w) else { return false }
            return size.height >= screenSize.height - 1  // 화면 전체 (Dock 막대·메뉴 같은 작은 창은 제외)
        }
        guard hasDockOverlay else { return false }
        // Mission Control에만 있는 위쪽 데스크탑 목록 막대 (바탕화면 보기·앱 윈도우 보기에는 없다)
        return windows.contains { w in
            (w[kCGWindowOwnerName as String] as? String) == "WindowManager"
                && (w[kCGWindowName as String] as? String) == "Spaces Bar"
                && coversWidth(w) != nil
        }
    }
}
