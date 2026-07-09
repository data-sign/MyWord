//
//  CategoriesView.swift
//  MyWord — iOS 앱
//
//  "카테고리" 탭 — 5개 카테고리(영화·책·유명인사·드라마·시) 그리드.
//  각 셀은 카테고리 상징 컬러·SF Symbol·문장 수를 보여주고,
//  탭하면 해당 카테고리의 명언 목록(CategoryDetailView)으로 이동한다.
//

import SwiftUI

struct CategoriesView: View {

    @EnvironmentObject private var store: QuoteStore

    /// 2열 그리드
    private let columns = [
        GridItem(.flexible(), spacing: DesignSystem.Spacing.medium),
        GridItem(.flexible(), spacing: DesignSystem.Spacing.medium)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.paper.ignoresSafeArea()

                ScrollView {
                    LazyVGrid(columns: columns, spacing: DesignSystem.Spacing.medium) {
                        ForEach(QuoteCategory.allCases) { category in
                            NavigationLink(value: category) {
                                CategoryCell(
                                    category: category,
                                    count: store.quotes(in: category).count
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, DesignSystem.Spacing.large)
                    .padding(.top, DesignSystem.Spacing.medium)
                    .padding(.bottom, DesignSystem.Spacing.xxLarge)
                }
            }
            .navigationTitle("카테고리")
            .navigationDestination(for: QuoteCategory.self) { category in
                CategoryDetailView(category: category)
            }
        }
    }
}

/// 카테고리 그리드 셀 — 뮤트 톤 컬러 원 안의 심볼 + 표시명 + 문장 수
private struct CategoryCell: View {

    let category: QuoteCategory
    let count: Int

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.medium) {
            Image(systemName: category.symbolName)
                .font(.title2)
                .foregroundStyle(category.color)
                .frame(width: 56, height: 56)
                .background(
                    Circle().fill(category.color.opacity(0.14))
                )

            VStack(spacing: DesignSystem.Spacing.xSmall) {
                Text(category.displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DesignSystem.ink)
                Text("\(count)개의 문장")
                    .font(.caption2)
                    .foregroundStyle(DesignSystem.inkSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Spacing.large)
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

#Preview("카테고리 탭") {
    CategoriesView()
        .environmentObject(QuoteStore.shared)
}
