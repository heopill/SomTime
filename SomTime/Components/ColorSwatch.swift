//
//  ColorSwatch.swift
//  SomTime
//

import SwiftUI

/// 시계 색상 선택 원 (48 터치 영역, 32 색 원, 선택 시 textPrimary 2pt 링).
/// 줄무늬 색상은 원도 줄무늬로 칠하고, 잠긴 스페셜 색상은 오른쪽 아래에 자물쇠를 붙인다
struct ColorSwatch: View {
    let clockColor: ClockColor
    let isSelected: Bool
    var isLocked = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ClockFillView(fill: clockColor.fill, fontSize: 32) { color in
                Circle()
                    .fill(color)
            }
            .frame(width: 32, height: 32)
            .overlay(alignment: .bottomTrailing) {
                if isLocked {
                    LockBadge()
                        .offset(x: 4, y: 4)
                }
            }
            .frame(width: 48, height: 48)
            .overlay {
                Circle()
                    .strokeBorder(isSelected ? Color(.textPrimary) : Color.clear, lineWidth: 2)
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(clockColor.nameKey))
        .accessibilityValue(isLocked ? Text("accessibilityLocked") : Text(verbatim: ""))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    VStack(spacing: 6) {
        HStack(spacing: 6) {
            ForEach(ClockColor.basicColors, id: \.self) { clockColor in
                ColorSwatch(clockColor: clockColor, isSelected: clockColor == .amber) {}
            }
        }
        HStack(spacing: 6) {
            ForEach(ClockColor.specialColors, id: \.self) { clockColor in
                ColorSwatch(clockColor: clockColor, isSelected: false, isLocked: clockColor != .pine) {}
            }
        }
    }
    .padding(Spacing.screenHorizontal)
    .background(Color(.background))
}
