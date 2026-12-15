import CoreGraphics
import Foundation

/// Mission Control(Ctrl+↑)이 열려 있는지 **이벤트가 왔을 때 한 번만** 확인한다 (주기 확인 아님, ARCHITECTURE §5).
///
/// 배경 (2026-12-15 사용자 보고, 화면 녹화로 확인): Mission Control 안에서 패널 창 크기를 바꾸면, 시스템이 예전 모습
/// (펼친 크기의 검은 상자)을 다시 그린 뒤 줄이는 애니메이션을 한 번 더 보여 줘서 노치가 두 번 열렸다 닫히는 것처럼 보인다.
/// 앱의 상태 판단은 한 번 펼치고 한 번 접었다 (로그 확인).
///
/// 판별 근거 (2026-12-15 이 맥에서 실측, macOS 27.2): Mission Control이 열려 있을 때만 Dock 프로세스가
/// 화면 전체 크기의 창(레이어 20 = Dock 창 레벨)을 화면에 띄운다. 평소에는 이런 창이 없다.
/// 창 이름은 읽지 않는다 (화면 기록 권한 없이 읽을 수 있는 소유자·레이어·크기만 사용).
/// 공개 API가 없어 이 방식에 기댄다. macOS가 바뀌어 못 알아채면 예전처럼 동작할 뿐 다른 문제는 없다.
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
        return windows.contains { w in
            guard (w[kCGWindowOwnerName as String] as? String) == "Dock",
                  (w[kCGWindowLayer as String] as? Int) == dockLevel,
                  let bounds = w[kCGWindowBounds as String] as? [String: Any],
                  let width = (bounds["Width"] as? NSNumber)?.doubleValue,
                  let height = (bounds["Height"] as? NSNumber)?.doubleValue else { return false }
            // 화면을 거의 다 덮는 창만 (Dock 막대·메뉴 같은 작은 창은 제외)
            return width >= screenSize.width - 1 && height >= screenSize.height - 1
        }
    }
}
