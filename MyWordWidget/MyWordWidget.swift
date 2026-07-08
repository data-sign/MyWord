//
//  MyWordWidget.swift
//  MyWordWidget — "오늘의 명언" 위젯 정의 + 타임라인 프로바이더
//
//  데이터 흐름 (기술설계서 §3.2):
//  - 위젯 프로세스는 QuoteStore를 "읽기 전용"으로만 사용한다.
//  - 타임라인 생성 직전 반드시 reload()로 App Group 파일을 다시 읽는다
//    (앱 프로세스가 명언을 추가/수정했을 수 있으므로).
//  - 오늘의 명언은 QuoteStore.todayQuote(for:) — 내부적으로
//    TodayQuote의 FNV-1a 안정 해시를 사용하므로 앱·워치와 항상 같은 문장이 나온다.
//  - 갱신 주기: 오늘(지금)·내일(자정) 2개 엔트리 + .after(자정) 정책.
//    자정에 두 번째 엔트리로 즉시 전환되고, 그 직후 타임라인이 재생성된다.
//    (WidgetKit 예산 문제로 자정 재생성이 늦어져도 두 번째 엔트리 덕분에
//     화면에는 이미 "내일의 명언"이 표시된다)
//

import SwiftUI
import WidgetKit

// MARK: - 타임라인 엔트리

/// "오늘의 명언" 타임라인 엔트리
struct QuoteEntry: TimelineEntry {
    /// 이 엔트리가 화면에 표시되기 시작하는 시각
    let date: Date
    /// 표시할 명언. 후보가 비어 있는 비정상 상황에서만 nil.
    let quote: Quote?
}

// MARK: - 타임라인 프로바이더

struct QuoteTimelineProvider: TimelineProvider {

    /// 위젯 갤러리·로딩 중 표시용 플레이스홀더.
    /// 저장소 접근 없이 기본 내장 명언으로 즉시 반환한다 (WidgetKit이 자동 리댁션 처리).
    func placeholder(in context: Context) -> QuoteEntry {
        QuoteEntry(date: Date(), quote: DefaultQuotes.book.first)
    }

    /// 위젯 갤러리 미리보기 스냅숏 — 실제 오늘의 명언을 보여 준다.
    func getSnapshot(in context: Context, completion: @escaping (QuoteEntry) -> Void) {
        // QuoteStore는 @Published를 갱신하므로 메인 스레드에서 사용한다 (설계 계약)
        DispatchQueue.main.async {
            let store = QuoteStore.shared
            store.reload()
            let quote = store.todayQuote() ?? DefaultQuotes.book.first
            completion(QuoteEntry(date: Date(), quote: quote))
        }
    }

    /// 자정 갱신 타임라인: [지금 → 오늘의 명언, 자정 → 내일의 명언], 자정 이후 재생성.
    func getTimeline(in context: Context, completion: @escaping (Timeline<QuoteEntry>) -> Void) {
        DispatchQueue.main.async {
            let store = QuoteStore.shared
            // 앱 프로세스가 App Group 파일을 갱신했을 수 있으므로 반드시 다시 읽는다
            store.reload()

            let now = Date()
            let midnight = TodayQuote.nextMidnight(after: now)

            let entries = [
                QuoteEntry(date: now, quote: store.todayQuote(for: now)),
                // midnight는 "내일의 시작" 시각이므로 dateSeed가 내일 날짜로 계산된다
                QuoteEntry(date: midnight, quote: store.todayQuote(for: midnight)),
            ]

            // 자정이 지나면 타임라인을 다시 만들어 그다음 날 엔트리를 준비한다
            completion(Timeline(entries: entries, policy: .after(midnight)))
        }
    }
}

// MARK: - 위젯 정의

/// "오늘의 명언" 위젯.
/// 탭하면 기본 동작으로 MyWord 앱이 열린다 (별도 딥링크 불필요 — 기획 v1 범위).
struct MyWordWidget: Widget {

    /// 위젯 종류 식별자 (변경 시 사용자가 배치한 위젯이 사라지므로 고정)
    static let kind = "MyWordWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: QuoteTimelineProvider()) { entry in
            QuoteWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("오늘의 명언")
        .description("하루 한 문장, 오늘의 명언을 홈 화면과 잠금 화면에서 만나 보세요.")
        .supportedFamilies([
            .systemSmall,          // 문장 요약 + 출처
            .systemMedium,         // 문장 전체 + 출처 + 카테고리
            .accessoryRectangular, // 잠금 화면 두 줄
            .accessoryInline,      // 잠금 화면 한 줄
        ])
    }
}

// MARK: - 미리보기 (Xcode 15 WidgetKit 프리뷰)

#Preview("Small", as: .systemSmall) {
    MyWordWidget()
} timeline: {
    QuoteEntry(date: .now, quote: DefaultQuotes.movie[0])
}

#Preview("Medium", as: .systemMedium) {
    MyWordWidget()
} timeline: {
    QuoteEntry(date: .now, quote: DefaultQuotes.book[1])
}

#Preview("잠금 화면 직사각형", as: .accessoryRectangular) {
    MyWordWidget()
} timeline: {
    QuoteEntry(date: .now, quote: DefaultQuotes.poem[0])
}

#Preview("잠금 화면 인라인", as: .accessoryInline) {
    MyWordWidget()
} timeline: {
    QuoteEntry(date: .now, quote: DefaultQuotes.figure[0])
}
