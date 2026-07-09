//
//  CategoryDetailView.swift
//  MyWord — iOS 앱
//
//  카테고리별 명언 목록.
//  카드 목록 안에서는 카테고리 라벨을 숨기고(중복 방지),
//  스와이프로 즐겨찾기를 토글할 수 있다.
//

import SwiftUI

struct CategoryDetailView: View {

    @EnvironmentObject private var store: QuoteStore

    let category: QuoteCategory

    /// 해당 카테고리 명언 (기본 명언은 시딩 순서 유지, 사용자 명언은 뒤에 추가됨)
    private var quotes: [Quote] {
        store.quotes(in: category)
    }

    var body: some View {
        List {
            ForEach(quotes) { quote in
                QuoteCardView(quote: quote, showsCategoryLabel: false)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(
                        top: DesignSystem.Spacing.small,
                        leading: DesignSystem.Spacing.large,
                        bottom: DesignSystem.Spacing.small,
                        trailing: DesignSystem.Spacing.large
                    ))
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button {
                            store.toggleFavorite(id: quote.id)
                        } label: {
                            Label(
                                quote.isFavorite ? "해제" : "즐겨찾기",
                                systemImage: quote.isFavorite ? "heart.slash" : "heart"
                            )
                        }
                        .tint(DesignSystem.terracotta)
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(DesignSystem.paper.ignoresSafeArea())
        .navigationTitle(category.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // 타이틀 옆 카테고리 심볼 — 담백한 포인트
            ToolbarItem(placement: .topBarTrailing) {
                Image(systemName: category.symbolName)
                    .foregroundStyle(category.color)
            }
        }
    }
}

#Preview("카테고리 상세") {
    NavigationStack {
        CategoryDetailView(category: .poem)
    }
    .environmentObject(QuoteStore.shared)
}
