//
//  FavoritesView.swift
//  MyWord — iOS 앱
//
//  "즐겨찾기" 탭 — 하트한 명언 모아보기.
//  기본/사용자 명언 구분 없이 최근 생성 순으로 보여주고, 스와이프로 해제한다.
//

import SwiftUI

struct FavoritesView: View {

    @EnvironmentObject private var store: QuoteStore

    private var favorites: [Quote] {
        store.favorites
    }

    var body: some View {
        NavigationStack {
            Group {
                if favorites.isEmpty {
                    emptyState
                } else {
                    favoriteList
                }
            }
            .background(DesignSystem.paper.ignoresSafeArea())
            .navigationTitle("즐겨찾기")
        }
    }

    // MARK: - 서브뷰

    private var favoriteList: some View {
        List {
            ForEach(favorites) { quote in
                QuoteCardView(quote: quote)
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
                            Label("해제", systemImage: "heart.slash")
                        }
                        .tint(DesignSystem.terracotta)
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    /// 즐겨찾기가 비어 있을 때의 안내
    private var emptyState: some View {
        VStack(spacing: DesignSystem.Spacing.medium) {
            Image(systemName: "heart")
                .font(.largeTitle)
                .foregroundStyle(DesignSystem.inkSecondary)
            Text("마음에 드는 문장에 하트를 눌러 보세요")
                .font(.footnote)
                .foregroundStyle(DesignSystem.inkSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("즐겨찾기 탭") {
    FavoritesView()
        .environmentObject(QuoteStore.shared)
}
