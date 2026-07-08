//
//  Quote.swift
//  MyWord — Shared
//
//  명언 데이터 모델. 모든 타깃이 공유하며 JSON(Codable)으로 저장/전송된다.
//

import Foundation

/// 명언 한 건
///
/// - JSON 저장(App Group 파일)과 워치 전송(스냅숏 인코딩)에 그대로 쓰이므로
///   프로퍼티 이름을 변경하면 마이그레이션이 필요하다. v1에서는 변경 금지.
struct Quote: Identifiable, Codable, Hashable {
    /// 고유 식별자. 기본 내장 명언은 고정 UUID를 사용해 기기 간 정합성을 보장한다.
    let id: UUID
    /// 명언 본문
    var text: String
    /// 출처 (인물·작품명)
    var source: String
    /// 카테고리
    var category: QuoteCategory
    /// 사용자가 직접 추가한 명언 여부
    var isUserCreated: Bool
    /// 즐겨찾기 여부
    var isFavorite: Bool
    /// 생성 시각 (기본 명언은 고정 시각으로 시딩)
    var createdAt: Date

    init(
        id: UUID = UUID(),
        text: String,
        source: String,
        category: QuoteCategory,
        isUserCreated: Bool = false,
        isFavorite: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.text = text
        self.source = source
        self.category = category
        self.isUserCreated = isUserCreated
        self.isFavorite = isFavorite
        self.createdAt = createdAt
    }
}
