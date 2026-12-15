//
//  IslandIcon+Name.swift
//  SomTime
//

import SwiftUI

// 화면에 표시할 이름 (앱 전용: 위젯 확장은 이름을 쓰지 않으므로 Shared에 두지 않는다)
extension IslandIcon {
    var nameKey: LocalizedStringKey {
        switch self {
        case .clock: return "islandIconClock"
        case .snowflake: return "islandIconSnowflake"
        case .gift: return "islandIconGift"
        case .cloudSnow: return "islandIconCloudSnow"
        case .star: return "islandIconStar"
        case .pawprint: return "islandIconPawprint"
        case .heart: return "islandIconHeart"
        }
    }
}
