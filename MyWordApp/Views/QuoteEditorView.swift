//
//  QuoteEditorView.swift
//  MyWord — iOS 앱
//
//  나의 명언 작성/수정 시트.
//  문장(세리프 TextEditor) · 출처 · 카테고리 Picker를 입력받아 QuoteStore에 반영한다.
//

import SwiftUI

struct QuoteEditorView: View {

    /// 작성 모드 — 새로 추가 또는 기존 명언 수정
    enum Mode {
        case add
        case edit(Quote)
    }

    @EnvironmentObject private var store: QuoteStore
    @Environment(\.dismiss) private var dismiss

    let mode: Mode

    @State private var text: String
    @State private var source: String
    @State private var category: QuoteCategory

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .add:
            _text = State(initialValue: "")
            _source = State(initialValue: "")
            _category = State(initialValue: .book)
        case .edit(let quote):
            _text = State(initialValue: quote.text)
            _source = State(initialValue: quote.source)
            _category = State(initialValue: quote.category)
        }
    }

    /// 저장 가능 여부 — 문장은 비워둘 수 없다
    private var canSave: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var navigationTitle: String {
        switch mode {
        case .add:  return "새 명언"
        case .edit: return "명언 수정"
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("문장") {
                    TextEditor(text: $text)
                        .font(.body)
                        .fontDesign(.serif)
                        .lineSpacing(5)
                        .foregroundStyle(DesignSystem.ink)
                        .frame(minHeight: 140)
                        .scrollContentBackground(.hidden)
                }

                Section("출처") {
                    TextField("인물 또는 작품명", text: $source)
                }

                Section("카테고리") {
                    Picker("카테고리", selection: $category) {
                        ForEach(QuoteCategory.allCases) { category in
                            Label(category.displayName, systemImage: category.symbolName)
                                .tag(category)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(category.color)
                }
            }
            .scrollContentBackground(.hidden)
            .background(DesignSystem.paper.ignoresSafeArea())
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { save() }
                        .disabled(!canSave)
                }
            }
        }
    }

    // MARK: - 동작

    private func save() {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSource = source.trimmingCharacters(in: .whitespacesAndNewlines)
        // 출처가 비어 있으면 "미상"으로 저장한다
        let finalSource = trimmedSource.isEmpty ? "미상" : trimmedSource

        switch mode {
        case .add:
            let quote = Quote(
                text: trimmedText,
                source: finalSource,
                category: category,
                isUserCreated: true
            )
            store.add(quote)

        case .edit(let original):
            // id·즐겨찾기·생성 시각은 유지하고 입력 값만 반영한다
            var updated = original
            updated.text = trimmedText
            updated.source = finalSource
            updated.category = category
            store.update(updated)
        }

        dismiss()
    }
}

#Preview("명언 작성 시트") {
    QuoteEditorView(mode: .add)
        .environmentObject(QuoteStore.shared)
}
