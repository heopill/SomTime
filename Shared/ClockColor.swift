//
//  ClockColor.swift
//  SomTime
//

import SwiftUI

/// 설정에서 고르는 시계 색상 (시계 숫자와 강조색으로 함께 쓰임).
/// 스페셜 색상은 포인트로 하나씩 잠금해제해야 쓸 수 있다. 원본 값은 지갑의 해제 기록에도 쓰이므로 바꾸지 않는다
nonisolated enum ClockColor: String, CaseIterable, Codable {
    case white
    case amber
    case mint
    case sky
    case lavender
    case coral
    case pine
    case cranberry
    /// 시계 글자 · 아이콘을 빨강 · 초록 사탕 줄무늬로 칠한다
    case christmas
    /// 시계 글자 · 아이콘을 빨강 · 흰색 사탕 줄무늬로 칠한다
    case candyCane

    /// 스페셜 색상 하나를 잠금해제하는 데 드는 포인트
    static let unlockPrice = 50

    /// 처음부터 쓸 수 있는 기본 색상 (설정 화면 첫째 줄)
    static var basicColors: [ClockColor] {
        return allCases.filter { !$0.isSpecial }
    }

    /// 포인트로 잠금해제하는 스페셜 색상 (설정 화면 둘째 줄)
    static var specialColors: [ClockColor] {
        return allCases.filter(\.isSpecial)
    }

    /// 포인트로 잠금해제해야 쓸 수 있는지 여부
    var isSpecial: Bool {
        switch self {
        case .white, .amber, .mint, .sky, .lavender, .coral: return false
        case .pine, .cranberry, .christmas, .candyCane: return true
        }
    }

    /// 잠금해제하는 데 드는 포인트 (기본 색상은 무료)
    var price: Int {
        return isSpecial ? Self.unlockPrice : 0
    }

    /// 강조색 (토글, 선택 테두리, 기본 버튼 배경, 다이나믹 아일랜드 테두리). 크리스마스는 초록, 캔디케인은 빨강을 쓴다
    @MainActor var color: Color {
        switch self {
        case .white: return Color(.clockWhite)
        case .amber: return Color(.clockAmber)
        case .mint: return Color(.clockMint)
        case .sky: return Color(.clockSky)
        case .lavender: return Color(.clockLavender)
        case .coral: return Color(.clockCoral)
        case .pine: return Color(.clockPine)
        case .cranberry: return Color(.clockCranberry)
        case .christmas: return Color(.clockPine)
        case .candyCane: return Color(.clockHollyRed)
        }
    }

    /// 시계 글자 · 아이콘을 칠하는 색 (크리스마스 · 캔디케인은 두 색 줄무늬)
    @MainActor var fill: ClockFill {
        switch self {
        case .christmas: return ClockFill(first: Color(.clockHollyRed), second: Color(.clockPine))
        case .candyCane: return ClockFill(first: Color(.clockHollyRed), second: Color(.clockWhite))
        default: return ClockFill(color)
        }
    }
}

extension EnvironmentValues {
    /// 사용자가 고른 시계 색상 (켜진 토글, 선택 테두리, 기본 버튼 배경에 쓰이는 강조색)
    // 기본값은 메인 액터 밖에서 만들어지므로 생성된 심볼 대신 에셋 이름으로 만든다 (= ClockColor.amber.color)
    @Entry var clockAccent: Color = Color("ClockAmber")
    /// 사용자가 고른 시계 색상으로 시계 글자 · 아이콘을 칠하는 색 (크리스마스 · 캔디케인은 줄무늬)
    @Entry var clockFill: ClockFill = ClockFill(Color("ClockAmber"))
}
