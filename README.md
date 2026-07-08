# MyWord — 하루 한 문장, 명언 앱

하루에 한 문장, 마음에 남는 명언을 만나는 감성 명언 앱입니다.
앱을 열지 않아도 **홈/잠금 화면 위젯**, **일일 알림**, **애플워치(앱·컴플리케이션)**로
명언이 일상에 스며듭니다. 디자인 컨셉은 "조용한 서재" — 크림 화이트 종이 위 세리프 문장.

- 플랫폼: iOS 17+ / watchOS 10+ · Swift 5.9 / SwiftUI · 외부 의존성 없음
- 카테고리: 영화 · 책 · 유명인사 · 드라마 · 시 (기본 명언 52편 내장)
- 데이터: App Group(`group.com.datasign.myword`) JSON + WatchConnectivity 동기화

## 화면 구성

| 탭 | 내용 |
|---|---|
| 오늘 | 오늘의 명언 카드 (즐겨찾기·공유·새로 보기), 하루 첫 진입 시 팝업 카드 |
| 카테고리 | 5개 카테고리 그리드 → 카테고리별 명언 목록 |
| 나의 명언 | 내가 수집한 문장 추가·수정·삭제 |
| 즐겨찾기 | 하트한 명언 모아보기 |
| 설정 | 알림 시각/on-off, 순환에 내 명언 포함 여부, 앱 정보 |

여기에 홈/잠금 화면 위젯(Small·Medium·잠금 화면), 워치 앱(오늘의 명언·즐겨찾기),
워치 컴플리케이션(코너/인라인/직사각형)이 더해집니다.
앱·위젯·워치는 날짜 시드 기반 결정적 알고리즘으로 **같은 날 같은 문장**을 보여줍니다.

## 빌드 방법

프로젝트 파일은 [XcodeGen](https://github.com/yonaskolb/XcodeGen)으로 생성합니다.

```bash
brew install xcodegen   # 최초 1회 (2.38+ / Xcode 15+)
xcodegen generate       # MyWord.xcodeproj 생성
open MyWord.xcodeproj   # MyWord 스킴 → 실행
```

`MyWord.xcodeproj`는 생성물이므로 커밋하지 않습니다. 소스 파일을 추가하면 `xcodegen generate`를 다시 실행하세요.

## 저장소 구조

```
Shared/            공유 모듈 — 모델·저장소·오늘의 명언 알고리즘·디자인 시스템·기본 명언
MyWordApp/         iOS 앱 (탭 5개, 알림, 워치 동기화 송신)
MyWordWidget/      iOS 홈/잠금 화면 위젯
MyWordWatch/       watchOS 앱 (동기화 수신)
MyWordWatchWidget/ watchOS 컴플리케이션
Configs/           타깃별 entitlements / Info.plist
docs/              기획·설계 문서
```

## 문서

- [01 — 기획안](docs/01-기획안.md)
- [02 — 기술설계서](docs/02-기술설계서.md) — 아키텍처, 데이터 흐름, 공유 API 계약, 타깃 구성
