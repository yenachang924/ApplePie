# Profile compact fidelity report

- 기준: `/tmp/applepie-profile-baseline.png`와 Keynote slide 3/6 비교
- RED: compact height 기대값을 먼저 변경해 실패 조건 고정
- GREEN: compact height 164→144, 상하 padding 축소, compact의 중복 card surface 제거
- 보존: expanded에서 card surface·친구 목록, 편집/QR callback, Reduce Motion
- 검증: `FeatureModelTests` exit 0, Simulator build/test host 성공
- 시각 검증: `/tmp/applepie-profile-compact-after.png`에서 이중 surface와 하단 빈 공간 감소 확인
- 우려: 실기기 Dynamic Type 크기별 추가 확인 필요
