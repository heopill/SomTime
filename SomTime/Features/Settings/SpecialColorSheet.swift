//
//  SpecialColorSheet.swift
//  SomTime
//

import SwiftUI

/// 잠긴 스페셜 색상을 눌렀을 때 띄우는 미리보기 시트.
/// 이 색을 적용한 다이나믹 아일랜드 · PiP 시계를 보여 주고, 포인트가 충분하면 잠금해제할 수 있다 (해제하면 바로 이 색으로 바뀐다)
struct SpecialColorSheet: View {
    let color: ClockColor
    /// 미리보기에 쓸 표시 설정 (색상은 미리 볼 색으로 바꿔 넘긴다)
    let settings: ClockDisplaySettings
    /// PiP 시계 미리보기에서 함께 달릴 페이서
    let pacer: PipPacer
    let points: Int
    let onUnlock: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                header
                preview
                pointsRow
                unlockButton
            }
            .padding(.horizontal, Spacing.screenHorizontal)
            .padding(.top, 28)
            .padding(.bottom, Spacing.section)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color(.background))
        .clockColor(color)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// 지금 포인트로 잠금해제할 수 있는지 여부
    private var canAfford: Bool {
        return points >= color.price
    }

    /// "스페셜 색상" + 색상 이름
    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("specialColorBadge")
                .fontStyle(.caption)
                .foregroundStyle(Color(.textSecondary))
            Text(color.nameKey)
                .fontStyle(.screenTitle)
                .foregroundStyle(Color(.textPrimary))
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// 이 색을 적용한 아일랜드 · PiP 시계
    private var preview: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let time = ClockTimeFormatter.string(
                from: context.date,
                isTwentyFourHour: settings.isTwentyFourHour,
                showsSeconds: settings.showsSeconds,
                showsDayPeriod: settings.showsDayPeriod,
                design: settings.design
            )
            VStack(spacing: 18) {
                IslandPill(time: time, design: settings.design, icon: settings.islandIcon)
                PipClockWindow(time: time, design: settings.design, aspectRatio: .bar, pacer: pacer)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
        }
        .background(Color(.island), in: RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(Color(.border), lineWidth: 1)
        }
        .accessibilityHidden(true)
    }

    /// 보유 포인트
    private var pointsRow: some View {
        HStack {
            Text("pacerPoints")
                .foregroundStyle(Color(.textSecondary))
            Spacer(minLength: 12)
            Text("pacerPointsValue \(points)")
                .foregroundStyle(Color(.textPrimary))
        }
        .fontStyle(.rowLabel)
        .accessibilityElement(children: .combine)
    }

    /// 잠금해제 버튼 (포인트가 모자라면 부족한 포인트를 보여 주고 누를 수 없다)
    private var unlockButton: some View {
        VStack(alignment: .leading, spacing: 10) {
            PrimaryButton(
                title: canAfford ? "specialColorUnlockButton \(color.price)" : "pacerNotEnoughPoints \(color.price - points)",
                style: canAfford ? .accent : .neutral,
                action: onUnlock
            )
            .disabled(!canAfford)
            if !canAfford {
                Text("pointsEarnGuide")
                    .fontStyle(.caption)
                    .foregroundStyle(Color(.textSecondary))
            }
        }
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            SpecialColorSheet(
                color: .christmas,
                settings: ClockDisplaySettings(design: .classic, color: .christmas, isTwentyFourHour: true, showsSeconds: true, showsDayPeriod: true, islandIcon: .cloudSnow),
                pacer: .jogger,
                points: 30
            ) {}
        }
}
