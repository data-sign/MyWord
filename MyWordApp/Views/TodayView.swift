//
//  TodayView.swift
//  MyWord — iOS 앱
//
//  "오늘" 탭 — 오늘의 명언 전면 카드.
//  즐겨찾기 토글 · ShareLink 공유 · 다른 명언 랜덤 보기를 제공한다.
//

import SwiftUI

struct TodayView: View {

    @EnvironmentObject private var store: QuoteStore

    /// 랜덤 보기로 바꿔 본 명언의 id (nil이면 오늘의 명언 표시)
    @State private var overrideQuoteID: UUID?

    /// 현재 화면에 표시할 명언.
    /// store.quotes에서 매번 다시 찾아 즐겨찾기 토글이 즉시 반영되게 한다.
    private var displayedQuote: Quote? {
        if let id = overrideQuoteID,
           let quote = store.quotes.first(where: { $0.id == id }) {
            return quote
        }
        return store.todayQuote()
    }

    /// 지금 오늘의 명언 자체를 보고 있는지 여부
    private var isShowingTodayQuote: Bool {
        overrideQuoteID == nil || overrideQuoteID == store.todayQuote()?.id
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.paper.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: DesignSystem.Spacing.large) {
                        header

                        if let quote = displayedQuote {
                            QuoteCardView(quote: quote)
                                .id(quote.id) // 명언이 바뀌면 페이드로 교체
                                .transition(.opacity)

                            actionBar(for: quote)

                            if !isShowingTodayQuote {
                                backToTodayButton
                            }
                        } else {
                            emptyState
                        }

                        Spacer(minLength: DesignSystem.Spacing.xxLarge)
                    }
                    .padding(.horizontal, DesignSystem.Spacing.large)
                    .padding(.top, DesignSystem.Spacing.xLarge)
                    .animation(.easeInOut(duration: 0.25), value: displayedQuote?.id)
                }
            }
            .navigationTitle("오늘")
            .toolbarTitleDisplayMode(.inline)
        }
    }

    // MARK: - 서브뷰

    /// 날짜 + 인사 헤더
    private var header: some View {
        VStack(spacing: DesignSystem.Spacing.xSmall) {
            Text(Date().formatted(.dateTime.locale(Locale(identifier: "ko_KR"))
                .year().month(.wide).day().weekday(.wide)))
                .font(.footnote)
                .foregroundStyle(DesignSystem.inkSecondary)
            Text(isShowingTodayQuote ? "오늘의 명언" : "다른 명언")
                .font(.title2.weight(.semibold))
                .foregroundStyle(DesignSystem.ink)
        }
        .frame(maxWidth: .infinity)
    }

    /// 즐겨찾기 · 공유 · 랜덤 보기 버튼 줄
    private func actionBar(for quote: Quote) -> some View {
        HStack(spacing: DesignSystem.Spacing.xLarge) {
            // 즐겨찾기 토글
            Button {
                store.toggleFavorite(id: quote.id)
            } label: {
                actionLabel(
                    title: quote.isFavorite ? "해제" : "즐겨찾기",
                    systemImage: quote.isFavorite ? "heart.fill" : "heart",
                    tint: quote.isFavorite ? DesignSystem.terracotta : DesignSystem.inkSecondary
                )
            }

            // 공유
            ShareLink(item: shareText(for: quote)) {
                actionLabel(title: "공유", systemImage: "square.and.arrow.up",
                            tint: DesignSystem.inkSecondary)
            }

            // 다른 명언 랜덤 보기
            Button {
                showRandomQuote(excluding: quote.id)
            } label: {
                actionLabel(title: "새로 보기", systemImage: "arrow.2.squarepath",
                            tint: DesignSystem.inkSecondary)
            }
        }
        .buttonStyle(.plain)
    }

    private func actionLabel(title: String, systemImage: String, tint: Color) -> some View {
        VStack(spacing: DesignSystem.Spacing.xSmall) {
            Image(systemName: systemImage)
                .font(.title3)
            Text(title)
                .font(.caption2)
        }
        .foregroundStyle(tint)
        .frame(minWidth: 56)
    }

    /// "오늘의 명언으로 돌아가기" 버튼
    private var backToTodayButton: some View {
        Button {
            overrideQuoteID = nil
        } label: {
            Label("오늘의 명언으로 돌아가기", systemImage: "sun.max")
                .font(.footnote)
                .foregroundStyle(DesignSystem.inkSecondary)
        }
        .buttonStyle(.plain)
    }

    private var emptyState: some View {
        VStack(spacing: DesignSystem.Spacing.medium) {
            Image(systemName: "quote.opening")
                .font(.largeTitle)
                .foregroundStyle(DesignSystem.inkSecondary)
            Text("표시할 명언이 없습니다")
                .font(.footnote)
                .foregroundStyle(DesignSystem.inkSecondary)
        }
        .padding(.top, DesignSystem.Spacing.xxLarge)
    }

    // MARK: - 동작

    /// 순환 후보 중 현재 명언을 제외하고 하나를 랜덤 선택한다.
    private func showRandomQuote(excluding currentID: UUID) {
        let candidates = store.rotationQuotes().filter { $0.id != currentID }
        guard let next = candidates.randomElement() else { return }
        overrideQuoteID = next.id
    }

    /// 공유용 텍스트: "문장" — 출처
    private func shareText(for quote: Quote) -> String {
        "\u{201C}\(quote.text)\u{201D} — \(quote.source)"
    }
}

#Preview("오늘 탭") {
    TodayView()
        .environmentObject(QuoteStore.shared)
}
