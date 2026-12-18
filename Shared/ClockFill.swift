//
//  ClockFill.swift
//  SomTime
//

import SwiftUI

/// 시계를 칠하는 색. 한 색이거나, 두 색을 비스듬한 사탕 줄무늬로 번갈아 쓰는 색이다.
/// 줄무늬는 시계 글자 · 아일랜드 아이콘 · 페이서 · 색상 원에 모두 쓴다
nonisolated struct ClockFill: Equatable, Sendable {
    /// 첫째 색 (한 색이면 전체 색)
    let first: Color
    /// 줄무늬의 둘째 색
    let second: Color
    /// 줄무늬로 칠하는지 여부
    let isStriped: Bool

    /// 한 색으로 칠한다
    init(_ color: Color) {
        first = color
        second = color
        isStriped = false
    }

    /// 두 색 줄무늬로 칠한다
    init(first: Color, second: Color) {
        self.first = first
        self.second = second
        isStriped = true
    }
}

/// 시계 글자 · 아이콘 · 페이서 · 색상 원을 시계 색으로 그린다. 줄무늬면 같은 내용을 두 색으로 그려 각각 자기 색 띠만 남기고 겹친다.
/// 글자에 그라데이션을 입혔을 때 실기기에서 초가 멈춘 적이 있어, 글자는 항상 단색으로 그리고 줄무늬는 모양으로 잘라 만든다
struct ClockFillView<Content: View>: View {
    let fill: ClockFill
    /// 줄무늬 굵기의 기준이 되는 글자 · 아이콘 크기
    let fontSize: CGFloat
    /// 받은 색 하나로 칠한 내용
    @ViewBuilder let content: (Color) -> Content

    var body: some View {
        if fill.isStriped {
            // overlay와 달리 두 내용이 같은 크기를 제안받아, 글자가 줄어들어도 정확히 겹친다
            ZStack {
                content(fill.first)
                    .clipShape(CandyStripes(fontSize: fontSize, isSecond: false))
                content(fill.second)
                    .clipShape(CandyStripes(fontSize: fontSize, isSecond: true))
                    .accessibilityHidden(true)
            }
        } else {
            content(fill.first)
        }
    }
}

/// 사탕 줄무늬에서 한 색이 차지하는 띠들. 글자 폭이 달라져도 굵기와 기울기가 같다
nonisolated struct CandyStripes: Shape {
    let fontSize: CGFloat
    /// 둘째 색의 띠인지 여부 (첫째 색의 띠와 번갈아 나온다)
    let isSecond: Bool

    /// 띠 하나의 굵기 (글자 크기의 배수)
    private static let widthRatio: CGFloat = 0.3
    /// 띠가 늘어서는 방향의 기울기
    private static let angle = Angle.degrees(25)
    /// 첫째 색 띠를 둘째 색 밑으로 조금 넓혀, 두 색 사이에 배경이 비치지 않게 한다 (pt)
    private static let overlap: CGFloat = 0.25

    /// 영역을 넉넉히 덮는 띠들을 왼쪽 위부터 비스듬히 만든다
    func path(in rect: CGRect) -> Path {
        let width = fontSize * Self.widthRatio
        guard width > 0 else { return Path(rect) }

        // along은 띠가 늘어서는 방향, across는 띠가 뻗는 방향
        let along = CGVector(dx: cos(Self.angle.radians), dy: sin(Self.angle.radians))
        let across = CGVector(dx: -along.dy, dy: along.dx)
        let reach = rect.width + rect.height + fontSize
        let pairCount = Int(((rect.width * along.dx + rect.height * along.dy) / (width * 2)).rounded(.up))
        let inset = isSecond ? 0 : -Self.overlap

        var path = Path()
        for pair in -1...(pairCount + 1) {
            let start = width * CGFloat(pair * 2 + (isSecond ? 1 : 0))
            let edges = (start + inset, start + width - inset)
            path.addLines([
                (edges.0, -reach), (edges.1, -reach), (edges.1, reach), (edges.0, reach),
            ].map { distance, offset in
                CGPoint(
                    x: rect.minX + along.dx * distance + across.dx * offset,
                    y: rect.minY + along.dy * distance + across.dy * offset
                )
            })
            path.closeSubpath()
        }

        return path
    }
}
