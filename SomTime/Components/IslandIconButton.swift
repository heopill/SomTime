//
//  IslandIconButton.swift
//  SomTime
//

import SwiftUI

/// 아일랜드 아이콘 선택 버튼 (44 터치 영역, 지름 40 island 원 안에 아이콘).
/// 아이콘은 시계 색(줄무늬 색상은 사선 줄무늬)으로 칠하고, 선택하면 textPrimary 2pt 링을 두른다. 잠긴 아이콘은 흐린 색에 자물쇠를 붙인다
struct IslandIconButton: View {
    let icon: IslandIcon
    let isSelected: Bool
    let isLocked: Bool
    let action: () -> Void

    @Environment(\.clockFill) private var fill

    var body: some View {
        Button(action: action) {
            ClockFillView(fill: isLocked ? ClockFill(Color(.placeholder)) : fill, fontSize: 16) { color in
                Image(systemName: icon.systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(color)
            }
            .frame(width: 40, height: 40)
            .background(Color(.island), in: Circle())
            .overlay {
                Circle()
                    .strokeBorder(isSelected ? Color(.textPrimary) : Color(.border), lineWidth: isSelected ? 2 : 1)
            }
            .overlay(alignment: .bottomTrailing) {
                if isLocked {
                    LockBadge()
                        .offset(x: 3, y: 3)
                }
            }
            .frame(width: Spacing.minTouchTarget, height: Spacing.minTouchTarget)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(icon.nameKey))
        .accessibilityValue(isLocked ? Text("accessibilityLocked") : Text(verbatim: ""))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    HStack(spacing: 0) {
        ForEach(IslandIcon.allCases, id: \.self) { icon in
            IslandIconButton(icon: icon, isSelected: icon == .clock, isLocked: !icon.isFree) {}
                .frame(maxWidth: .infinity)
        }
    }
    .padding(Spacing.screenHorizontal)
    .background(Color(.background))
}
