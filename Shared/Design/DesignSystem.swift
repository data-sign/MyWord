//
//  DesignSystem.swift
//  MyWord — Shared
//
//  "조용한 서재" 디자인 시스템.
//  크림 화이트 배경 + 잉크 텍스트, 카테고리별 뮤트 톤 포인트 컬러, 넉넉한 간격.
//  라이트/다크 모드를 완전 지원한다. (다크: 딥 차콜 배경 + 웜 그레이 텍스트)
//
//  iOS·watchOS 양쪽에서 컴파일된다:
//  - iOS: UIColor(dynamicProvider:)로 시스템 다크모드에 자동 대응
//  - watchOS: 항상 어두운 환경이므로 다크 변형을 사용
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum DesignSystem {

    // MARK: - 적응형 컬러 헬퍼

    /// 라이트/다크 모드에 따라 자동으로 바뀌는 컬러를 만든다.
    static func adaptive(light: Color, dark: Color) -> Color {
        #if os(watchOS)
        // watchOS는 트레이트 기반 다크모드가 없고 배경이 항상 어두우므로 다크 변형 고정
        return dark
        #elseif canImport(UIKit)
        return Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
        #else
        return light
        #endif
    }

    // MARK: - 기본 팔레트 ("조용한 서재")

    /// 화면 배경 — 크림 화이트 / 딥 차콜
    static let paper = adaptive(
        light: Color(red: 0.973, green: 0.957, blue: 0.925),
        dark: Color(red: 0.106, green: 0.102, blue: 0.094)
    )

    /// 카드 배경 — 종이에 인쇄된 듯한 살짝 밝은 면
    static let card = adaptive(
        light: Color(red: 0.992, green: 0.984, blue: 0.961),
        dark: Color(red: 0.149, green: 0.145, blue: 0.133)
    )

    /// 본문 텍스트 — 잉크 블랙 / 웜 그레이
    static let ink = adaptive(
        light: Color(red: 0.165, green: 0.153, blue: 0.133),
        dark: Color(red: 0.894, green: 0.871, blue: 0.827)
    )

    /// 보조 텍스트 (출처·라벨)
    static let inkSecondary = adaptive(
        light: Color(red: 0.443, green: 0.420, blue: 0.376),
        dark: Color(red: 0.663, green: 0.639, blue: 0.596)
    )

    /// 옅은 구분선
    static let divider = adaptive(
        light: Color(red: 0.871, green: 0.847, blue: 0.800),
        dark: Color(red: 0.239, green: 0.231, blue: 0.212)
    )

    // MARK: - 카테고리 뮤트 톤 컬러

    /// 세이지 그린 — 책
    static let sage = adaptive(
        light: Color(red: 0.463, green: 0.557, blue: 0.443),
        dark: Color(red: 0.639, green: 0.718, blue: 0.612)
    )

    /// 더스크 블루 — 영화
    static let duskBlue = adaptive(
        light: Color(red: 0.373, green: 0.459, blue: 0.576),
        dark: Color(red: 0.588, green: 0.671, blue: 0.784)
    )

    /// 테라코타 — 드라마
    static let terracotta = adaptive(
        light: Color(red: 0.729, green: 0.427, blue: 0.325),
        dark: Color(red: 0.851, green: 0.588, blue: 0.494)
    )

    /// 모브 — 시
    static let mauve = adaptive(
        light: Color(red: 0.565, green: 0.435, blue: 0.537),
        dark: Color(red: 0.729, green: 0.608, blue: 0.702)
    )

    /// 앰버 — 유명인사
    static let amber = adaptive(
        light: Color(red: 0.749, green: 0.549, blue: 0.243),
        dark: Color(red: 0.871, green: 0.694, blue: 0.416)
    )

    /// 카테고리 → 뮤트 톤 컬러 매핑
    static func color(for category: QuoteCategory) -> Color {
        switch category {
        case .movie:  return duskBlue
        case .book:   return sage
        case .figure: return amber
        case .drama:  return terracotta
        case .poem:   return mauve
        }
    }

    /// 카테고리 → SF Symbol 매핑 (QuoteCategory.symbolName과 동일 값)
    static func symbolName(for category: QuoteCategory) -> String {
        category.symbolName
    }

    // MARK: - 간격 (넉넉한 여백)

    enum Spacing {
        /// 4pt
        static let xSmall: CGFloat = 4
        /// 8pt
        static let small: CGFloat = 8
        /// 16pt
        static let medium: CGFloat = 16
        /// 24pt
        static let large: CGFloat = 24
        /// 32pt
        static let xLarge: CGFloat = 32
        /// 48pt
        static let xxLarge: CGFloat = 48
    }

    // MARK: - 모서리 반경

    enum Radius {
        /// 명언 카드
        static let card: CGFloat = 20
        /// 버튼·칩
        static let chip: CGFloat = 12
    }
}
