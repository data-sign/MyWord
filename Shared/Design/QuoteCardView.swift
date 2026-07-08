//
//  QuoteCardView.swift
//  MyWord — Shared
//
//  공용 명언 카드 뷰 — "종이에 인쇄된 듯한" 카드.
//  큰따옴표 오너먼트 + 세리프 본문 + 산세리프 출처/카테고리 라벨.
//  iOS 앱(오늘 탭·목록·팝업)과 워치 앱에서 함께 사용한다.
//  (위젯은 크기 제약이 강하므로 이 카드를 참고해 자체 레이아웃을 구성해도 된다)
//

import SwiftUI

/// 공용 명언 카드.
///
/// - `style: .regular` — iPhone 화면용 (기본)
/// - `style: .compact` — 워치 등 좁은 화면용 (작은 타이포·간격)
struct QuoteCardView: View {

    /// 카드 크기 스타일
    enum Style {
        case regular
        case compact
    }

    let quote: Quote
    var style: Style = .regular
    /// 카테고리 라벨 표시 여부 (카테고리 목록 안에서는 중복이므로 숨길 수 있다)
    var showsCategoryLabel: Bool = true

    private var isCompact: Bool { style == .compact }

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? DesignSystem.Spacing.small : DesignSystem.Spacing.medium) {

            // 큰따옴표 오너먼트 — 카테고리 컬러의 세리프 따옴표
            Text("\u{201C}")
                .font(.system(size: isCompact ? 34 : 48, weight: .bold, design: .serif))
                .foregroundStyle(quote.category.color)
                // 따옴표 글리프의 아래 여백을 잘라내 시각적으로 붙여 준다
                .frame(height: isCompact ? 18 : 26, alignment: .top)
                .clipped()
                .accessibilityHidden(true)

            // 명언 본문 — 책처럼, 세리프
            Text(quote.text)
                .font(isCompact ? .footnote : .title3)
                .fontDesign(.serif)
                .lineSpacing(isCompact ? 3 : 6)
                .foregroundStyle(DesignSystem.ink)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)

            // 출처 + 카테고리 — 도구는 담백하게, 산세리프
            HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Spacing.small) {
                Text("— \(quote.source)")
                    .font(isCompact ? .caption2 : .footnote)
                    .foregroundStyle(DesignSystem.inkSecondary)
                    .lineLimit(2)

                Spacer(minLength: 0)

                if showsCategoryLabel {
                    Label(quote.category.displayName, systemImage: quote.category.symbolName)
                        .font(.caption2)
                        .foregroundStyle(quote.category.color)
                        .labelStyle(.titleAndIcon)
                }
            }
        }
        .padding(isCompact ? DesignSystem.Spacing.medium : DesignSystem.Spacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.card, style: .continuous)
                .fill(DesignSystem.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.card, style: .continuous)
                .strokeBorder(DesignSystem.divider, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}

#Preview("명언 카드") {
    VStack(spacing: DesignSystem.Spacing.large) {
        QuoteCardView(quote: DefaultQuotes.movie[0])
        QuoteCardView(quote: DefaultQuotes.poem[2], style: .compact)
    }
    .padding()
    .background(DesignSystem.paper)
}
