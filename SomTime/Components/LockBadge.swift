//
//  LockBadge.swift
//  SomTime
//

import SwiftUI

/// 포인트로 잠금해제해야 하는 항목의 오른쪽 아래에 붙이는 작은 자물쇠 (지름 16)
struct LockBadge: View {
    var body: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: 8, weight: .bold))
            .foregroundStyle(Color(.textPrimary))
            .frame(width: 16, height: 16)
            .background(Color(.surfaceRaised), in: Circle())
            .overlay {
                Circle()
                    .strokeBorder(Color(.background), lineWidth: 1.5)
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    LockBadge()
        .padding(Spacing.screenHorizontal)
        .background(Color(.background))
}
