//
//  MyWordWatchWidget.swift
//  MyWordWatchWidget — "오늘의 명언" 컴플리케이션 정의 + 타임라인 프로바이더
//
//  데이터 접근 방식 (기술설계서 §1·§3.1 — 명시적 계약):
//  - 워치 위젯 익스텐션은 iPhone 의 App Group 컨테이너에 접근할 수 없다.
//    대신 "워치 자체의" App Group(group.com.datasign.myword, watchOS 측 컨테이너)을
//    워치 앱과 공유한다. 워치 앱의 PhoneSyncManager 가 아이폰 스냅숏을 수신해
//    QuoteStore.applySnapshot 으로 이 컨테이너의 quotes.json 에 캐시하고,
//    본 익스텐션은 같은 파일을 QuoteStore 로 읽기만 한다.
//  - 워치 앱이 한 번도 실행되지 않아 캐시가 비어 있으면 QuoteStore 가
//    고정 UUID 기본 명언(DefaultQuotes)을 시딩한다. TodayQuote 의
//    FNV-1a 결정적 알고리즘 덕분에 이 경우에도 아이폰과 동일한 문장이 나온다.
//  - 갱신: [지금 → 오늘의 명언, 자정 → 내일의 명언] 2개 엔트리 + .after(자정) 정책.
//    자정에 두 번째 엔트리로 즉시 전환되므로 타임라인 재생성이 늦어져도
//    화면에는 이미 새 날짜의 문장이 표시된다. (iOS 위젯과 동일한 전략)
//

import SwiftUI
import WidgetKit

// MARK: - 타임라인 엔트리

/// 컴플리케이션 타임라인 엔트리
struct ComplicationEntry: TimelineEntry {
    /// 이 엔트리가 표시되기 시작하는 시각
    let date: Date
    /// 표시할 명언. 후보가 비어 있는 비정상 상황에서만 nil.
    let quote: Quote?
}

// MARK: - 타임라인 프로바이더

struct ComplicationTimelineProvider: TimelineProvider {

    /// 갤러리·로딩 플레이스홀더 — 저장소 접근 없이 기본 명언으로 즉시 반환
    func placeholder(in context: Context) -> ComplicationEntry {
        ComplicationEntry(date: Date(), quote: DefaultQuotes.book.first)
    }

    /// 갤러리 미리보기 스냅숏 — 실제 오늘의 명언
    func getSnapshot(in context: Context, completion: @escaping (ComplicationEntry) -> Void) {
        // QuoteStore 는 @Published 를 갱신하므로 메인 스레드에서 사용한다 (설계 계약)
        DispatchQueue.main.async {
            let store = QuoteStore.shared
            store.reload()
            let quote = store.todayQuote() ?? DefaultQuotes.book.first
            completion(ComplicationEntry(date: Date(), quote: quote))
        }
    }

    /// 자정 갱신 타임라인
    func getTimeline(in context: Context, completion: @escaping (Timeline<ComplicationEntry>) -> Void) {
        DispatchQueue.main.async {
            let store = QuoteStore.shared
            // 워치 앱이 스냅숏을 새로 캐시했을 수 있으므로 반드시 다시 읽는다 (읽기 전용)
            store.reload()

            let now = Date()
            let midnight = TodayQuote.nextMidnight(after: now)

            let entries = [
                ComplicationEntry(date: now, quote: store.todayQuote(for: now)),
                // midnight 는 "내일의 시작" 시각이므로 내일의 명언으로 계산된다
                ComplicationEntry(date: midnight, quote: store.todayQuote(for: midnight)),
            ]

            completion(Timeline(entries: entries, policy: .after(midnight)))
        }
    }
}

// MARK: - 컴플리케이션 정의

/// "오늘의 명언" 컴플리케이션. 탭하면 워치 앱이 열린다.
struct MyWordWatchWidget: Widget {

    /// 위젯 종류 식별자 (변경 시 사용자가 배치한 컴플리케이션이 사라지므로 고정)
    static let kind = "MyWordWatchWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: ComplicationTimelineProvider()) { entry in
            ComplicationEntryView(entry: entry)
        }
        .configurationDisplayName("오늘의 명언")
        .description("손목에서 바로 오늘의 명언을 만나 보세요.")
        .supportedFamilies([
            .accessoryCorner,      // 코너 — 따옴표 오너먼트 + 곡선 라벨
            .accessoryCircular,    // 원형 — 따옴표 + 카테고리 심볼
            .accessoryInline,      // 인라인 — 한 줄 요약
            .accessoryRectangular, // 직사각형 — 문장 요약 + 출처
        ])
    }
}
