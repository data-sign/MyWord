//
//  QuoteWidgetViews.swift
//  MyWordWidget — 위젯 패밀리별 뷰 ("조용한 서재" 디자인)
//
//  - 홈 화면(systemSmall/Medium): DesignSystem 팔레트(크림 배경·잉크 텍스트·카테고리 뮤트 톤),
//    세리프 본문 + 산세리프 출처, 큰따옴표 오너먼트.
//  - 잠금 화면(accessoryRectangular/Inline): 위젯 렌더링 모드(vibrant — 단색 틴트)를 고려해
//    고정 컬러를 쓰지 않고 시스템 primary/secondary 계층만 사용한다.
//  - iOS 17 필수 API인 containerBackground(for: .widget)를 모든 패밀리에 적용한다.
//

import SwiftUI
import WidgetKit

// MARK: - 엔트리 루트 뷰 (패밀리 분기)

struct QuoteWidgetEntryView: View {

    @Environment(\.widgetFamily) private var family

    let entry: QuoteEntry

    /// 잠금 화면(액세서리) 계열 여부
    private var isAccessoryFamily: Bool {
        switch family {
        case .accessoryRectangular, .accessoryInline:
            return true
        default:
            return false
        }
    }

    var body: some View {
        Group {
            if let quote = entry.quote {
                switch family {
                case .systemMedium:
                    MediumQuoteView(quote: quote)
                case .accessoryRectangular:
                    RectangularQuoteView(quote: quote)
                case .accessoryInline:
                    InlineQuoteView(quote: quote)
                default: // .systemSmall 및 그 외
                    SmallQuoteView(quote: quote)
                }
            } else {
                // 후보 명언이 비어 있는 비정상 상황 — 앱을 한 번 열면 시딩된다
                EmptyQuoteView(isAccessory: isAccessoryFamily)
            }
        }
        // iOS 17 위젯 필수: 컨테이너 배경.
        // 잠금 화면 계열은 시스템이 배경을 그리므로 투명 처리, 홈 화면은 크림/차콜 종이 배경.
        .containerBackground(for: .widget) {
            if isAccessoryFamily {
                Color.clear
            } else {
                DesignSystem.paper
            }
        }
    }
}

// MARK: - systemSmall: 문장 요약 + 출처

struct SmallQuoteView: View {

    let quote: Quote

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xSmall) {

            // 큰따옴표 오너먼트 — 카테고리 뮤트 톤 컬러
            QuoteOrnament(color: quote.category.color, size: 26, height: 14)

            // 본문 요약 — 세리프, 4줄 제한
            Text(quote.text)
                .font(.footnote)
                .fontDesign(.serif)
                .lineSpacing(2)
                .foregroundStyle(DesignSystem.ink)
                .lineLimit(4)
                .minimumScaleFactor(0.85)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)

            // 출처 — 산세리프
            Text("— \(quote.source)")
                .font(.caption2)
                .foregroundStyle(DesignSystem.inkSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - systemMedium: 문장 전체 + 출처 + 카테고리

struct MediumQuoteView: View {

    let quote: Quote

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.small) {

            QuoteOrnament(color: quote.category.color, size: 32, height: 17)

            // 문장 전체 — 세리프, 여유 있는 행간
            Text(quote.text)
                .font(.subheadline)
                .fontDesign(.serif)
                .lineSpacing(3)
                .foregroundStyle(DesignSystem.ink)
                .lineLimit(4)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)

            // 출처 + 카테고리 라벨
            HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Spacing.small) {
                Text("— \(quote.source)")
                    .font(.caption)
                    .foregroundStyle(DesignSystem.inkSecondary)
                    .lineLimit(1)

                Spacer(minLength: 0)

                Label(quote.category.displayName, systemImage: quote.category.symbolName)
                    .font(.caption2)
                    .foregroundStyle(quote.category.color)
                    .labelStyle(.titleAndIcon)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - accessoryRectangular: 잠금 화면 두 줄

/// 잠금 화면 직사각형. vibrant 렌더링 모드(단색)에서는 컬러가 무시되므로
/// primary/secondary 계층 대비만으로 정보를 전달한다.
struct RectangularQuoteView: View {

    @Environment(\.widgetRenderingMode) private var renderingMode

    let quote: Quote

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(quote.text)
                .font(.footnote)
                .fontDesign(.serif)
                .foregroundStyle(.primary)
                .lineLimit(2)
                .minimumScaleFactor(0.9)
                // 틴트(accented) 모드에서 본문이 포인트 컬러를 받도록
                .widgetAccentable()

            Text("— \(quote.source)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - accessoryInline: 잠금 화면 한 줄

/// 잠금 화면 인라인 — 시스템이 단일 텍스트 라인만 렌더링하므로 Text 하나로 구성.
struct InlineQuoteView: View {

    let quote: Quote

    var body: some View {
        Text("\u{201C}\(quote.text)\u{201D}")
            .lineLimit(1)
    }
}

// MARK: - 공용 파츠

/// 큰따옴표 오너먼트. 글리프 하단 여백을 잘라내 본문에 시각적으로 붙인다 (QuoteCardView와 동일 기법).
struct QuoteOrnament: View {

    let color: Color
    /// 폰트 크기
    let size: CGFloat
    /// 잘라낸 뒤 차지할 높이
    let height: CGFloat

    var body: some View {
        Text("\u{201C}")
            .font(.system(size: size, weight: .bold, design: .serif))
            .foregroundStyle(color)
            .frame(height: height, alignment: .top)
            .clipped()
            .accessibilityHidden(true)
    }
}

/// 후보가 비어 있을 때의 폴백 뷰 (정상 흐름에서는 나타나지 않음)
struct EmptyQuoteView: View {

    let isAccessory: Bool

    var body: some View {
        if isAccessory {
            Text("MyWord — 앱에서 명언을 준비해 주세요")
                .font(.caption2)
                .lineLimit(2)
        } else {
            VStack(spacing: DesignSystem.Spacing.small) {
                Image(systemName: "quote.opening")
                    .font(.title3)
                    .foregroundStyle(DesignSystem.inkSecondary)
                Text("앱을 열면 오늘의 명언이 준비돼요")
                    .font(.caption)
                    .foregroundStyle(DesignSystem.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
