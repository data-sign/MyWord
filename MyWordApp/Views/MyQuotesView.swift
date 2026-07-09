//
//  MyQuotesView.swift
//  MyWord — iOS 앱
//
//  "나의 명언" 탭 — 사용자가 직접 추가한 명언 목록.
//  + 버튼으로 작성 시트를 열고, 행을 탭하면 수정 시트, 스와이프로 삭제한다.
//

import SwiftUI

struct MyQuotesView: View {

    @EnvironmentObject private var store: QuoteStore

    /// 작성/수정 시트 대상 (nil이면 시트 없음)
    @State private var editorTarget: EditorTarget?

    /// 사용자 명언 (최근 생성 순 — QuoteStore.userQuotes와 동일 기준)
    private var userQuotes: [Quote] {
        store.userQuotes
    }

    var body: some View {
        NavigationStack {
            Group {
                if userQuotes.isEmpty {
                    emptyState
                } else {
                    quoteList
                }
            }
            .background(DesignSystem.paper.ignoresSafeArea())
            .navigationTitle("나의 명언")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editorTarget = .new
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("명언 추가")
                }
            }
            .sheet(item: $editorTarget) { target in
                switch target {
                case .new:
                    QuoteEditorView(mode: .add)
                case .edit(let quote):
                    QuoteEditorView(mode: .edit(quote))
                }
            }
        }
    }

    // MARK: - 서브뷰

    private var quoteList: some View {
        List {
            ForEach(userQuotes) { quote in
                Button {
                    editorTarget = .edit(quote)
                } label: {
                    MyQuoteRow(quote: quote)
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(
                    top: DesignSystem.Spacing.small,
                    leading: DesignSystem.Spacing.large,
                    bottom: DesignSystem.Spacing.small,
                    trailing: DesignSystem.Spacing.large
                ))
            }
            .onDelete(perform: deleteQuotes)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    /// 아직 추가한 명언이 없을 때의 안내
    private var emptyState: some View {
        VStack(spacing: DesignSystem.Spacing.medium) {
            Image(systemName: "square.and.pencil")
                .font(.largeTitle)
                .foregroundStyle(DesignSystem.inkSecondary)
            Text("마음에 남은 문장을 기록해 보세요")
                .font(.footnote)
                .foregroundStyle(DesignSystem.inkSecondary)
            Button {
                editorTarget = .new
            } label: {
                Text("첫 명언 추가하기")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(DesignSystem.ink)
                    .padding(.vertical, DesignSystem.Spacing.small)
                    .padding(.horizontal, DesignSystem.Spacing.large)
                    .background(
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.chip, style: .continuous)
                            .strokeBorder(DesignSystem.divider, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 동작

    /// 스와이프 삭제 (표시 배열의 인덱스를 실제 명언으로 매핑해 삭제)
    private func deleteQuotes(at offsets: IndexSet) {
        let targets = offsets.map { userQuotes[$0] }
        for quote in targets {
            store.delete(quote)
        }
    }
}

// MARK: - 시트 대상

/// 작성/수정 시트 식별 대상
private enum EditorTarget: Identifiable {
    case new
    case edit(Quote)

    var id: String {
        switch self {
        case .new:              return "new"
        case .edit(let quote):  return quote.id.uuidString
        }
    }
}

// MARK: - 행 뷰

/// 나의 명언 목록 행 — 세리프 본문 요약 + 출처 + 카테고리 라벨
private struct MyQuoteRow: View {

    let quote: Quote

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.small) {
            Text(quote.text)
                .font(.subheadline)
                .fontDesign(.serif)
                .lineSpacing(4)
                .lineLimit(3)
                .foregroundStyle(DesignSystem.ink)

            HStack(alignment: .firstTextBaseline, spacing: DesignSystem.Spacing.small) {
                Text("— \(quote.source)")
                    .font(.caption)
                    .foregroundStyle(DesignSystem.inkSecondary)
                    .lineLimit(1)

                Spacer(minLength: 0)

                if quote.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.caption2)
                        .foregroundStyle(DesignSystem.terracotta)
                        .accessibilityLabel("즐겨찾기됨")
                }

                Label(quote.category.displayName, systemImage: quote.category.symbolName)
                    .font(.caption2)
                    .foregroundStyle(quote.category.color)
            }
        }
        .padding(DesignSystem.Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.card, style: .continuous)
                .fill(DesignSystem.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.card, style: .continuous)
                .strokeBorder(DesignSystem.divider, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview("나의 명언 탭") {
    MyQuotesView()
        .environmentObject(QuoteStore.shared)
}
