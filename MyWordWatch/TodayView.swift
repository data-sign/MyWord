//
//  TodayView.swift
//  MyWordWatch — 오늘의 명언 카드
//
//  작은 화면 대응:
//  - 전체를 ScrollView 로 감싸 긴 문장도 크라운으로 스크롤해 읽을 수 있다.
//  - 공용 QuoteCardView 를 .compact 스타일로 사용한다 (세리프 본문 유지).
//  - 오늘의 명언은 store.todayQuote() — FNV-1a 결정적 알고리즘이라
//    아이폰 앱·위젯·컴플리케이션과 항상 같은 문장이 나온다.
//

import SwiftUI

/// 오늘의 명언 화면 (워치)
struct TodayView: View {

    @EnvironmentObject private var store: QuoteStore

    /// 날짜 헤더 포맷터 (예: "7월 8일 화요일")
    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 EEEE"
        return formatter
    }()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.small) {

                    // 날짜 헤더 — 도구는 담백하게, 산세리프
                    Text(Self.dateFormatter.string(from: Date()))
                        .font(.caption2)
                        .foregroundStyle(DesignSystem.inkSecondary)
                        .padding(.leading, DesignSystem.Spacing.xSmall)

                    if let quote = store.todayQuote() {
                        // 공용 명언 카드 (compact — 세리프 본문 + 큰따옴표 오너먼트)
                        QuoteCardView(quote: quote, style: .compact)

                        favoriteButton(for: quote)
                    } else {
                        // 후보가 비어 있는 비정상 상황 (시딩 덕분에 사실상 발생하지 않음)
                        Text("표시할 명언이 없어요")
                            .font(.footnote)
                            .foregroundStyle(DesignSystem.inkSecondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, DesignSystem.Spacing.large)
                    }
                }
                .padding(.horizontal, DesignSystem.Spacing.xSmall)
                .padding(.bottom, DesignSystem.Spacing.small)
            }
            .navigationTitle("오늘")
            .background(DesignSystem.paper.ignoresSafeArea())
        }
    }

    /// 즐겨찾기 토글 버튼 — 로컬 즉시 반영 + 아이폰에 토글 요청(도달 가능 시)
    private func favoriteButton(for quote: Quote) -> some View {
        Button {
            PhoneSyncManager.shared.toggleFavorite(id: quote.id)
        } label: {
            Label(
                quote.isFavorite ? "즐겨찾기 해제" : "즐겨찾기",
                systemImage: quote.isFavorite ? "heart.fill" : "heart"
            )
            .font(.footnote)
        }
        .tint(quote.isFavorite ? DesignSystem.terracotta : DesignSystem.inkSecondary)
    }
}

#Preview("오늘 (워치)") {
    TodayView()
        .environmentObject(QuoteStore.shared)
}
