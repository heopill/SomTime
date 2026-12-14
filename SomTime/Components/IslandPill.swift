//
//  IslandPill.swift
//  SomTime
//

import SwiftUI

/// 다이나믹 아일랜드 모양 미리보기 (높이 37). 꺼지면 폭 126, 켜지면 최소 폭 220에 아일랜드 아이콘과 시간을 보여준다.
/// 줄무늬 색상은 아이콘과 시간을 모두 사선 줄무늬로 칠한다
struct IslandPill: View {
    let time: String
    let design: ClockDesign
    var icon: IslandIcon = ClockSettingsStorage.DefaultValue.islandIcon
    var isOn: Bool = true

    @Environment(\.clockFill) private var fill

    var body: some View {
        HStack {
            if isOn {
                ClockFillView(fill: fill, fontSize: 14) { color in
                    Image(systemName: icon.systemImage)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(color)
                }
                .accessibilityHidden(true)
                Spacer(minLength: 12)
                ClockFillView(fill: fill, fontSize: FontStyle.ClockPlacement.island.fontSize) { color in
                    Text(verbatim: time)
                        .fontStyle(.clock(design, placement: .island))
                        .foregroundStyle(color)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(minWidth: isOn ? 220 : 126, maxWidth: isOn ? nil : 126)
        .frame(height: 37)
        .fixedSize(horizontal: true, vertical: false)
        .background(Color(.island), in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(Color(.border), lineWidth: 1)
        }
    }
}

#Preview {
    VStack(spacing: Spacing.card) {
        IslandPill(time: "14:05:32", design: .classic)
        IslandPill(time: "2:05:32 PM", design: .dot)
        IslandPill(time: "14:05:32", design: .classic, icon: .snowflake)
            .clockColor(.christmas)
        IslandPill(time: "14:05:32", design: .classic, isOn: false)
    }
    .padding(Spacing.screenHorizontal)
    .background(Color(.background))
}
