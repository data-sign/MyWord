//
//  ComplicationViews.swift
//  MyWordWatchWidget — 컴플리케이션 패밀리별 뷰
//
//  "조용한 서재" 축소판:
//  - 문장은 세리프(.fontDesign(.serif)), 출처·라벨은 산세리프.
//  - 큰따옴표(") 오너먼트를 브랜드 시그니처로 사용한다.
//  - 컴플리케이션은 시스템이 틴트/리댁션을 제어하므로 컬러는 최소화하고
//    .widgetAccentable 로 시스템 틴트에 자연스럽게 순응한다.
//

import SwiftUI
import WidgetKit

// MARK: - 문장 요약 헬퍼

/// 작은 표면(코너 라벨·인라인)에 맞게 문장을 짧게 자르는 헬퍼
enum QuoteSummary {

    /// 문장을 limit 자 이내로 요약한다. 초과 시 말줄임표(…)를 붙인다.
    static func short(_ text: String, limit: Int) -> String {
        guard text.count > limit else { return text }
        let prefix = String(text.prefix(limit))
        let trimmed = prefix.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed + "…"
    }
}

// MARK: - 엔트리 뷰 (패밀리 분기)

struct ComplicationEntryView: View {

    @Environment(\.widgetFamily) private var family

    let entry: ComplicationEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryCorner:
                CornerComplicationView(quote: entry.quote)
            case .accessoryCircular:
                CircularComplicationView(quote: entry.quote)
            case .accessoryInline:
                InlineComplicationView(quote: entry.quote)
            default:
                // accessoryRectangular 및 미래의 알 수 없는 패밀리 폴백
                RectangularComplicationView(quote: entry.quote)
            }
        }
        // watchOS 10 / iOS 17 SDK: 위젯 뷰는 containerBackground 지정이 필수
        .containerBackground(for: .widget) { Color.clear }
    }
}

// MARK: - accessoryCorner

/// 코너 — 중앙에 따옴표 오너먼트, 곡선 라벨에 문장 요약
struct CornerComplicationView: View {

    let quote: Quote?

    var body: some View {
        Text("\u{201C}")
            .font(.system(size: 30, weight: .bold, design: .serif))
            // 따옴표 글리프는 상단 정렬이라 살짝 내려 시각적 중앙을 맞춘다
            .offset(y: 4)
            .widgetAccentable()
            .widgetLabel {
                Text(QuoteSummary.short(quote?.text ?? "오늘의 명언", limit: 24))
            }
    }
}

// MARK: - accessoryCircular

/// 원형 — 따옴표 오너먼트 + 카테고리 심볼
struct CircularComplicationView: View {

    let quote: Quote?

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: -3) {
                Text("\u{201C}")
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .frame(height: 14, alignment: .top)
                    .clipped()
                if let quote {
                    Image(systemName: quote.category.symbolName)
                        .font(.system(size: 11, weight: .medium))
                }
            }
            .widgetAccentable()
        }
    }
}

// MARK: - accessoryInline

/// 인라인 — 한 줄 요약 (시스템이 단일 텍스트만 렌더링)
struct InlineComplicationView: View {

    let quote: Quote?

    var body: some View {
        if let quote {
            Text("\u{201C}\(QuoteSummary.short(quote.text, limit: 22))\u{201D}")
        } else {
            Text("MyWord")
        }
    }
}

// MARK: - accessoryRectangular

/// 직사각형 — 문장 요약(세리프, 2줄) + 출처(산세리프, 1줄)
struct RectangularComplicationView: View {

    let quote: Quote?

    var body: some View {
        if let quote {
            VStack(alignment: .leading, spacing: 1) {
                Text(QuoteSummary.short(quote.text, limit: 60))
                    .font(.footnote)
                    .fontDesign(.serif)
                    .lineLimit(2)
                    .widgetAccentable()

                Text("— \(quote.source)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("오늘의 명언")
                .font(.footnote)
        }
    }
}

// MARK: - 미리보기

#Preview("코너", as: .accessoryCorner) {
    MyWordWatchWidget()
} timeline: {
    ComplicationEntry(date: .now, quote: DefaultQuotes.movie[0])
}

#Preview("원형", as: .accessoryCircular) {
    MyWordWatchWidget()
} timeline: {
    ComplicationEntry(date: .now, quote: DefaultQuotes.poem[0])
}

#Preview("인라인", as: .accessoryInline) {
    MyWordWatchWidget()
} timeline: {
    ComplicationEntry(date: .now, quote: DefaultQuotes.figure[0])
}

#Preview("직사각형", as: .accessoryRectangular) {
    MyWordWatchWidget()
} timeline: {
    ComplicationEntry(date: .now, quote: DefaultQuotes.book[0])
}
