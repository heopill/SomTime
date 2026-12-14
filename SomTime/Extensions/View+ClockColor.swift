//
//  View+ClockColor.swift
//  SomTime
//

import SwiftUI

extension View {
    /// 시계 색상을 강조색(clockAccent)과 시계 글자 색(clockFill)으로 함께 적용한다
    func clockColor(_ color: ClockColor) -> some View {
        return environment(\.clockAccent, color.color)
            .environment(\.clockFill, color.fill)
    }
}
