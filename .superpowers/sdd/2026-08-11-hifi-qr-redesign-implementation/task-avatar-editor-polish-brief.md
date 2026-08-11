# Task: Keynote 기준 캐릭터 편집 화면 보정

## 목표
- `8.3.key`의 노란 캐릭터 편집 화면처럼 선택 즉시 큰 미리보기 캐릭터가 변하게 한다.
- 배경색, 대표 이모지, 획득 스티커를 한 화면에서 편집한다.

## 범위
- `ProfileEditorView.swift`, `EmojiAvatarView.swift`, Profile UI 테스트만 수정 가능.

## 요구사항
- 상단 큰 미리보기는 원형 배경이며 avatar emoji·색·대표 sticker 변경을 즉시 반영한다.
- 색상·이모지는 원형 suggestion grid로 구성한다.
- 획득한 reward만 대표 sticker로 선택할 수 있다.
- 취소는 원본 복원, 확인은 저장하는 기존 흐름 유지.
- 선택 변화는 spring 또는 snappy animation, Reduce Motion이면 animation 제거.
- iOS 26 `glassEffect`는 toolbar/control에만 절제해 사용한다.
- 44pt hit target과 선택 접근성 label/trait를 유지한다.

## 제약
- Keynote: `/Users/appledeveloperacademy/Library/Mobile Documents/com~apple~Keynote/Documents/8.3.key`
- 데이터 모델, RootView, QR, MapFeature, 네트워크, 새 프레임워크·에셋 변경 금지.
- 기존 preset 배열을 그대로 사용해 학습자가 값을 수정할 수 있게 한다.

## 완료 조건
- draft 변경이 preview에 동일 source of truth로 반영된다.
- cancel/confirm 테스트와 Profile focused tests 통과.
- Simulator build 성공, self-review, 하나의 구현 커밋.
