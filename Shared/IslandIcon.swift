//
//  IslandIcon.swift
//  SomTime
//

import Foundation

/// 다이나믹 아일랜드 왼쪽 칸(Compact leading)에 보이는 아이콘.
/// 시계 아이콘은 무료이고, 나머지는 하나씩 포인트로 잠금해제한다.
/// 원본 값은 설정 · Live Activity 상태 · 지갑의 해제 기록에 저장되므로 바꾸지 않는다
nonisolated enum IslandIcon: String, CaseIterable, Codable, Sendable {
    case clock
    case snowflake
    case gift
    case cloudSnow
    case star
    case pawprint
    case heart

    /// 아이콘 하나를 잠금해제하는 데 드는 포인트
    static let unlockPrice = 50

    /// 포인트 없이 쓸 수 있는지 여부
    var isFree: Bool {
        return self == ClockSettingsStorage.DefaultValue.islandIcon
    }

    /// 잠금해제하는 데 드는 포인트 (시계 아이콘은 무료)
    var price: Int {
        return isFree ? 0 : Self.unlockPrice
    }

    /// SF Symbol 이름
    var systemImage: String {
        switch self {
        case .clock: return "clock"
        case .snowflake: return "snowflake"
        case .gift: return "gift"
        case .cloudSnow: return "cloud.snow"
        case .star: return "star"
        case .pawprint: return "pawprint"
        case .heart: return "heart"
        }
    }
}
