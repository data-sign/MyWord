//
//  FavoritesListView.swift
//  MyWordWatch — 즐겨찾기 목록
//
//  - NavigationStack + List: 행을 탭하면 전체 문장 카드(상세)로 이동한다.
//  - 데이터는 QuoteStore.favorites (아이폰 스냅숏이 반영된 워치 로컬 캐시).
//  - 상세 화면에서 즐겨찾기 해제 가능 — 해제 시 목록에서도 즉시 사라진다.
//

import SwiftUI

/// 즐겨찾기 목록 화면 (워치)
struct FavoritesListView: View {

    @EnvironmentObject private var store: QuoteStore

    var body: some View {
        NavigationStack {
            Group {
                if store.favorites.isEmpty {
                    emptyState
                } else {
                    favoritesList
                }
            }
            .navigationTitle("즐겨찾기")
            .background(DesignSystem.paper.ignoresSafeArea())
        }
    }

    /// 즐겨찾기 목록
    private var favoritesList: some View {
        List {
            ForEach(store.favorites) { quote in
                NavigationLink(value: quote.id) {
                    row(for: quote)
                }
                .listRowBackground(
                    RoundedRectangle(cornerRadius: DesignSystem.Radius.chip, style: .continuous)
                        .fill(DesignSystem.card)
                )
            }
        }
        .navigationDestination(for: UUID.self) { id in
            FavoriteDetailView(quoteID: id)
        }
    }

    /// 목록 행 — 문장 두 줄 요약(세리프) + 출처(산세리프)
    private func row(for quote: Quote) -> some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.xSmall) {
            Text(quote.text)
                .font(.footnote)
                .fontDesign(.serif)
                .foregroundStyle(DesignSystem.ink)
                .lineLimit(2)

            HStack(spacing: DesignSystem.Spacing.xSmall) {
                Image(systemName: quote.category.symbolName)
                    .font(.system(size: 10))
                    .foregroundStyle(quote.category.color)
                Text(quote.source)
                    .font(.caption2)
                    .foregroundStyle(DesignSystem.inkSecondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, DesignSystem.Spacing.xSmall)
    }

    /// 즐겨찾기가 없을 때의 빈 상태
    private var emptyState: some View {
        VStack(spacing: DesignSystem.Spacing.small) {
            Image(systemName: "heart")
                .font(.title3)
                .foregroundStyle(DesignSystem.inkSecondary)
            Text("즐겨찾기한 명언이\n아직 없어요")
                .font(.footnote)
                .foregroundStyle(DesignSystem.inkSecondary)
                .multilineTextAlignment(.center)
        }
    }
}

/// 즐겨찾기 상세 — 전체 문장 카드 + 즐겨찾기 해제 버튼
struct FavoriteDetailView: View {

    @EnvironmentObject private var store: QuoteStore

    /// 상세로 표시할 명언 id (store에서 조회해 항상 최신 상태를 반영)
    let quoteID: UUID

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.small) {
                if let quote = store.quotes.first(where: { $0.id == quoteID }) {
                    QuoteCardView(quote: quote, style: .compact)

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
                } else {
                    // 스냅숏 교체로 명언이 삭제된 경우
                    Text("명언을 찾을 수 없어요")
                        .font(.footnote)
                        .foregroundStyle(DesignSystem.inkSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, DesignSystem.Spacing.large)
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.xSmall)
            .padding(.bottom, DesignSystem.Spacing.small)
        }
        .navigationTitle("명언")
        .background(DesignSystem.paper.ignoresSafeArea())
    }
}

#Preview("즐겨찾기 (워치)") {
    FavoritesListView()
        .environmentObject(QuoteStore.shared)
}
