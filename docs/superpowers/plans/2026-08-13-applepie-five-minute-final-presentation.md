# ApplePie 5분 최종 발표 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 완성된 ApplePie의 핵심 경험과 실제 문제 해결 과정을 5분 안에 전달하는 9장 PPTX, 발표용 PDF, 따라 만들기용 상세 PDF를 제작한다.

**Architecture:** 최신 `feature/fixed-pohang-experience` worktree를 앱과 검증 사실의 기준으로 사용하고, 현재 workspace의 사용자 제공 누끼 화면을 시각 자산으로 사용한다. `@oai/artifact-tool`로 편집 가능한 16:9 PowerPoint를 생성하고, LibreOffice 또는 PowerPoint 호환 변환으로 발표 PDF를 만든 뒤, ReportLab 기반 가이드 PDF에 슬라이드별 배치·코드·대본을 기록한다.

**Tech Stack:** Swift/SwiftUI source evidence, Xcode/xcodebuild, `@oai/artifact-tool` JavaScript ES modules, presentation container tools, LibreOffice PDF export, ReportLab, Poppler rendering, PowerPoint speaker notes.

## Global Constraints

- 본편은 16:9, 9장, 한국어, 5분 발표 기준이다.
- 본편의 시각 방향은 ApplePie 지도 파랑, 프로필 노랑, pin 분홍을 사용한다.
- 제목은 최소 35pt, 본문은 최소 16pt, 덱 표지는 최소 50pt를 사용한다.
- 한 슬라이드에는 하나의 주장만 둔다.
- 전체 Xcode 창을 축소해 넣지 않고 실제 Swift 코드 6~12줄만 사용한다.
- 자동 테스트, build, signed build, 현장 GPS·실제 카메라·햅틱은 서로 다른 검증 범위로 표현한다.
- 사용자 친밀감이 향상됐다고 주장하지 않는다. 후속 사용자 검증 질문으로만 남긴다.
- 최종 출력은 `ApplePie-Foundation-Final-5min.pptx`, `ApplePie-Foundation-Final-5min.pdf`, `ApplePie-Foundation-Final-5min-Guide.pdf` 세 파일이다.
- 사용자 소유의 기존 미추적 파일 `docs/portfolio/ApplePie-Miro-Board-Procedure.md`와 `docs/portfolio/assets/miro/*.png`는 수정하거나 삭제하지 않는다.

---

## File Structure

- Create: `tmp/presentation/applepie-final-5min/source-notes.txt` — 앱, 코드, 검증, 이미지 출처 기록
- Create: `tmp/presentation/applepie-final-5min/content-plan.txt` — 슬라이드별 제목, 본문, 대본, 레이아웃 좌표
- Create: `tmp/presentation/applepie-final-5min/build-deck.mjs` — `@oai/artifact-tool` 기반 9장 PPTX 생성기
- Create: `tmp/presentation/applepie-final-5min/build-guide.py` — 따라 만들기용 PDF 생성기
- Create: `tmp/presentation/applepie-final-5min/assets/` — 발표용으로 자른 화면과 코드 이미지
- Create: `tmp/presentation/applepie-final-5min/rendered/` — PPTX와 PDF QA용 렌더 이미지
- Create: `docs/presentation/ApplePie-Foundation-Final-5min.pptx` — 수정 가능한 발표 자료
- Create: `docs/presentation/ApplePie-Foundation-Final-5min.pdf` — 청중용 9장 발표 PDF
- Create: `docs/presentation/ApplePie-Foundation-Final-5min-Guide.pdf` — 사용자가 따라 만들기 위한 상세 가이드

---

### Task 1: 최신 앱과 검증 근거 고정

**Files:**
- Read: `/Users/appledeveloperacademy/orca/ApplePie/.worktrees/fixed-pohang-experience/ApplePie/**/*.swift`
- Read: `/Users/appledeveloperacademy/orca/ApplePie/.worktrees/fixed-pohang-experience/ApplePieTests/**/*.swift`
- Read: `/Users/appledeveloperacademy/orca/ApplePie/.worktrees/fixed-pohang-experience/docs/portfolio/CBL-ACT-EC3-board-ready.md`
- Create: `tmp/presentation/applepie-final-5min/source-notes.txt`

**Interfaces:**
- Consumes: latest finished app worktree at commit `bc90031`
- Produces: verified source ledger containing exact commit, test result, build result, code symbols, and asset paths

- [ ] **Step 1: Create the task build directory**

Run:

```bash
mkdir -p tmp/presentation/applepie-final-5min/assets \
  tmp/presentation/applepie-final-5min/rendered \
  docs/presentation
```

Expected: all directories exist and no existing presentation output is overwritten.

- [ ] **Step 2: Record the exact latest source commit**

Run:

```bash
git -C /Users/appledeveloperacademy/orca/ApplePie/.worktrees/fixed-pohang-experience \
  log -1 --format='%H%n%ad%n%s' --date=iso-strict
```

Expected: commit begins with `bc90031` and the subject is `test: record fixed pohang validation`.

- [ ] **Step 3: Run fresh Simulator XCTest**

Run:

```bash
xcodebuild test \
  -project ApplePie.xcodeproj \
  -scheme ApplePie \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -derivedDataPath /tmp/ApplePiePresentationFreshTests
```

Working directory:

```text
/Users/appledeveloperacademy/orca/ApplePie/.worktrees/fixed-pohang-experience
```

Expected: exit `0`, `TEST SUCCEEDED`, and zero failures. Record the actual executed test count from the fresh output; do not copy the historical `197` if the fresh count differs.

- [ ] **Step 4: Run fresh Simulator build**

Run:

```bash
xcodebuild build \
  -project ApplePie.xcodeproj \
  -scheme ApplePie \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -derivedDataPath /tmp/ApplePiePresentationFreshBuild
```

Expected: exit `0` and `BUILD SUCCEEDED`.

- [ ] **Step 5: Run fresh generic signed iOS build**

Run:

```bash
xcodebuild build \
  -project ApplePie.xcodeproj \
  -scheme ApplePie \
  -destination 'generic/platform=iOS' \
  -allowProvisioningUpdates \
  -derivedDataPath /tmp/ApplePiePresentationFreshSignedBuild
```

Expected: exit `0` and `BUILD SUCCEEDED`. If signing credentials are unavailable, record the exact error and use only the latest verified signed-build record from the repository with its date.

- [ ] **Step 6: Extract exact source snippets**

Run:

```bash
nl -ba ApplePie/Features/MapFeature/VisitProximityEvaluator.swift | sed -n '1,38p'
nl -ba ApplePie/Features/MapFeature/PohangDistrictLayout.swift | sed -n '1,48p'
nl -ba ApplePie/Features/Profile/ProfileSheetRouteModel.swift | sed -n '1,120p'
nl -ba ApplePie/Features/QRExchange/QRCardCodec.swift | sed -n '1,72p'
rg -n 'stalePayload|friendProfileID|upsert|updatedAt' ApplePie/App/RootView.swift
```

Expected: every snippet used in the deck maps to a real symbol and line number in commit `bc90031`.

- [ ] **Step 7: Write `source-notes.txt`**

The ledger must contain:

```text
App source: feature/fixed-pohang-experience @ <full commit>
Fresh XCTest: <actual count> passed / 0 failed / <date and command>
Fresh Simulator build: <result / date and command>
Fresh generic signed build: <result / date and command or repository fallback>
Visual 1: docs/portfolio/assets/miro/early-wireframes-cutout.png (user-provided Figma collage)
Visual 2: docs/portfolio/assets/miro/map-profile-redesign-cutout.png (user-provided app redesign collage)
Visual 3: docs/portfolio/assets/miro/integrated-app-flow-cutout.png (user-provided integrated flow collage)
Code 1: VisitProximityEvaluator.evaluate
Code 2: PohangDistrictLayout.contentRect
Code 3: ProfileSheetRouteModel pending presentation
Code 4: QRCardCodec prefix / payload validation
```

- [ ] **Step 8: Verify the evidence ledger**

Run:

```bash
rg -n 'App source|Fresh XCTest|Fresh Simulator build|Fresh generic signed build|Visual [123]|Code [1234]' \
  tmp/presentation/applepie-final-5min/source-notes.txt
```

Expected: all required entries are present, with no `TBD`, `TODO`, or unverified success wording.

- [ ] **Step 9: Commit evidence metadata only**

Do not commit `/tmp` build products or DerivedData. Commit source notes only if the `tmp/` path is tracked by project policy; otherwise keep it as a build artifact and continue without a commit.

---

### Task 2: 발표 자산과 콘텐츠 원고 준비

**Files:**
- Read: `docs/portfolio/assets/miro/early-wireframes-cutout.png`
- Read: `docs/portfolio/assets/miro/map-profile-redesign-cutout.png`
- Read: `docs/portfolio/assets/miro/integrated-app-flow-cutout.png`
- Create: `tmp/presentation/applepie-final-5min/content-plan.txt`
- Create: `tmp/presentation/applepie-final-5min/assets/code-gps.png`
- Create: `tmp/presentation/applepie-final-5min/assets/code-map-canvas.png`
- Create: `tmp/presentation/applepie-final-5min/assets/code-qr-validation.png`

**Interfaces:**
- Consumes: Task 1 source ledger and exact source snippets
- Produces: final audience copy, speaker notes, crop manifest, and three high-resolution code panels

- [ ] **Step 1: Write the nine-slide content plan**

Use these exact audience-facing titles:

```text
1. 정말 쓸 만한 앱은 어떻게 탄생할까?
2. 친해지고 싶지만, 모임을 제안하기는 부담스럽다
3. 방문 경험이 프로필이 되고, 대화가 된다
4. 디자인을 앱으로 번역하다
5. 가까우면 정말 방문한 것일까?
6. 지도는 왜 계속 어긋났을까?
7. 멋있는 기술보다, 맞는 기술
8. 테스트가 통과했는데, 화면은 틀렸다
9. 내가 얻은 답
```

For each slide, write:

```text
[slide number]
title:
visible copy:
speaker notes:
source paths:
layout:
```

Speaker notes must fit the allotted `20, 30, 35, 30, 35, 35, 35, 45, 35` seconds.

- [ ] **Step 2: Generate code panels from exact source text**

Use a local syntax-highlighting renderer such as `pygmentize` if installed. The code panels must include only:

```swift
static let visitRadiusMeters = 100.0
static let maximumHorizontalAccuracyMeters = visitRadiusMeters
guard accuracy > 0,
      accuracy <= Self.maximumHorizontalAccuracyMeters else { ... }
return distance <= Self.visitRadiusMeters ? .eligible(...) : .outsideRadius(...)
```

```swift
static let measuredAlphaInset = CGPoint(x: 34, y: 15)
static func contentRect(in canvasSize: CGSize) -> CGRect { ... }
```

```swift
static let prefix = "applepie-card-v1:"
guard string.hasPrefix(prefix) else { ... }
guard data.base64URLEncodedString() == encodedPayload else { ... }
```

Do not invent syntax that differs from the source. Shorten with an ellipsis only between intact real lines.

- [ ] **Step 3: Validate every raster asset**

Run:

```bash
for f in docs/portfolio/assets/miro/*-cutout.png \
  tmp/presentation/applepie-final-5min/assets/code-*.png; do
  test -s "$f"
  sips -g pixelWidth -g pixelHeight -g hasAlpha "$f"
done
```

Expected: all images are readable, app collages retain alpha, and code panels are large enough to remain legible on a 1280×720 slide.

- [ ] **Step 4: Check copy and timing**

Run:

```bash
rg -n '^speaker notes:' tmp/presentation/applepie-final-5min/content-plan.txt
rg -n '친밀감이 향상|완벽히 검증|모든 실기기 검증 완료' \
  tmp/presentation/applepie-final-5min/content-plan.txt && exit 1 || true
```

Expected: nine speaker-note sections and no unsupported outcome claims.

---

### Task 3: 편집 가능한 9장 PPTX 생성

**Files:**
- Create: `tmp/presentation/applepie-final-5min/build-deck.mjs`
- Create: `docs/presentation/ApplePie-Foundation-Final-5min.pptx`
- Create: `tmp/presentation/applepie-final-5min/rendered/slide-01.png` through `slide-09.png`
- Create: `tmp/presentation/applepie-final-5min/rendered/deck-montage.webp`

**Interfaces:**
- Consumes: Task 2 content plan, app collages, code panels, and Task 1 evidence ledger
- Produces: editable PowerPoint with speaker notes and traceable source-note blocks

- [ ] **Step 1: Load presentation runtime dependencies**

Call `load_workspace_dependencies` and assign its returned absolute paths exactly to:

```text
RUNTIME_NODE
RUNTIME_NODE_MODULES
RUNTIME_BIN_DIR
```

Create:

```bash
ln -s "$RUNTIME_NODE_MODULES" tmp/presentation/applepie-final-5min/node_modules
```

Expected: `@oai/artifact-tool` resolves from the build directory without modifying the runtime dependency directory.

- [ ] **Step 2: Implement `build-deck.mjs` using `@oai/artifact-tool`**

The builder must:

```javascript
const presentation = Presentation.create({
  slideSize: { width: 1280, height: 720 },
});
```

Use the following global design tokens:

```javascript
const colors = {
  cream: "FFF9ED",
  sky: "DDF5FF",
  mapBlue: "56C6E8",
  deepBlue: "126EAA",
  profileYellow: "FFD43B",
  pinPink: "FF2F73",
  ink: "182026",
  muted: "5B6870",
  white: "FFFFFF",
};
```

Every slide must include named elements for inspectability:

```text
slide-title
primary-visual
primary-claim
slide-number
```

Add speaker notes with the slide script and a `[Sources]` block listing only local user-provided images, repository files, and verification records used on that slide.

- [ ] **Step 3: Build all nine slide compositions**

Required silhouettes:

```text
Slide 1: full-bleed app hero + minimal title
Slide 2: large problem statement + three-word causal flow
Slide 3: four-screen horizontal experience sequence
Slide 4: initial collage → responsibility split → redesign collage
Slide 5: 100m hypothesis → GPS code → boundary evidence
Slide 6: map Before → shared canvas code → map After
Slide 7: Network choice crossed out → criteria → QR result
Slide 8: tests → visual regression → corrected state, with three validation meanings
Slide 9: seven-step reasoning chain + final answer
```

Do not repeat the same full collage on multiple slides. Crop different parts of a source collage for distinct narrative jobs.

- [ ] **Step 4: Export PPTX and preview assets**

The builder must:

```javascript
for (const [index, slide] of presentation.slides.items.entries()) {
  const png = await presentation.export({ slide, format: "png", scale: 1 });
  // write slide-01.png ... slide-09.png
}
const montage = await presentation.export({ format: "webp", montage: true, scale: 1 });
const pptx = await PresentationFile.exportPptx(presentation);
await pptx.save(finalPptxPath);
```

Run:

```bash
RUNTIME_NODE="$RUNTIME_NODE" \
RUNTIME_NODE_MODULES="$RUNTIME_NODE_MODULES" \
RUNTIME_BIN_DIR="$RUNTIME_BIN_DIR" \
"$RUNTIME_NODE" tmp/presentation/applepie-final-5min/build-deck.mjs
```

Expected: nine PNG previews, one montage, and a non-empty PPTX.

- [ ] **Step 5: Run structural overflow validation**

Run:

```bash
RUNTIME_NODE="$RUNTIME_NODE" \
RUNTIME_NODE_MODULES="$RUNTIME_NODE_MODULES" \
RUNTIME_BIN_DIR="$RUNTIME_BIN_DIR" \
python3 "$SKILL_DIR/container_tools/slides_test.py" \
  docs/presentation/ApplePie-Foundation-Final-5min.pptx
```

Expected: no slide-canvas overflow errors.

- [ ] **Step 6: Inspect every rendered slide**

Inspect `slide-01.png` through `slide-09.png` individually at full size and verify:

```text
titles remain one line
no body text below 16pt
code is readable
screens are not distorted
no unintended overlaps
slide numbers are consistent
slides 3–8 have distinct silhouettes
```

Fix the builder and rerun Steps 4–6 until all conditions pass.

- [ ] **Step 7: Commit the PPTX**

```bash
git add docs/presentation/ApplePie-Foundation-Final-5min.pptx
git commit -m "docs: add ApplePie five-minute final deck"
```

---

### Task 4: 발표용 PDF 생성 및 검수

**Files:**
- Create: `docs/presentation/ApplePie-Foundation-Final-5min.pdf`
- Create: `tmp/presentation/applepie-final-5min/rendered/pdf-page-01.png` through `pdf-page-09.png`

**Interfaces:**
- Consumes: Task 3 final PPTX
- Produces: audience-facing PDF whose nine pages match the final slide render

- [ ] **Step 1: Export the PPTX to PDF**

Use the runtime-provided office binary or LibreOffice:

```bash
libreoffice --headless \
  --convert-to pdf \
  --outdir docs/presentation \
  docs/presentation/ApplePie-Foundation-Final-5min.pptx
```

Expected: `docs/presentation/ApplePie-Foundation-Final-5min.pdf` exists and is non-empty.

- [ ] **Step 2: Verify PDF metadata and page count**

Run:

```bash
pdfinfo docs/presentation/ApplePie-Foundation-Final-5min.pdf | \
  rg 'Pages|Page size|PDF version'
```

Expected: `Pages: 9` and widescreen landscape page geometry.

- [ ] **Step 3: Render every PDF page**

Run:

```bash
pdftoppm -png -r 144 \
  docs/presentation/ApplePie-Foundation-Final-5min.pdf \
  tmp/presentation/applepie-final-5min/rendered/pdf-page
```

Expected: nine PNG pages.

- [ ] **Step 4: Compare PPTX and PDF visually**

Inspect each corresponding PPTX preview and PDF page. Fix and regenerate if any of these appear:

```text
font substitution
unexpected line wrap
image crop shift
missing Korean glyph
black square or broken emoji
shape overlap
clipped code
```

- [ ] **Step 5: Commit the presentation PDF**

```bash
git add docs/presentation/ApplePie-Foundation-Final-5min.pdf
git commit -m "docs: export ApplePie five-minute final PDF"
```

---

### Task 5: 따라 만들기용 상세 PDF 제작

**Files:**
- Create: `tmp/presentation/applepie-final-5min/build-guide.py`
- Create: `docs/presentation/ApplePie-Foundation-Final-5min-Guide.pdf`
- Create: `tmp/presentation/applepie-final-5min/rendered/guide-page-01.png` onward

**Interfaces:**
- Consumes: final slide previews, speaker notes, content plan, source ledger
- Produces: step-by-step reconstruction guide with no dependence on PowerPoint speaker-note visibility

- [ ] **Step 1: Implement the guide generator with ReportLab**

The guide PDF must contain:

```text
Page 1: deck purpose, 5-minute arc, color palette, typography
Pages 2–10: one page per slide
Final page: asset index, code source index, verification wording, rehearsal checklist
```

Every slide page must include:

```text
slide preview
communication job
exact visible copy
layout measurements as percentages of 16:9 canvas
image and code source paths
speaker script
animation recommendation, if any
common mistake to avoid
```

Use a Korean-capable system font discovered with `fc-list :lang=ko family file` or macOS font lookup. Embed the selected font and fail rather than producing missing Korean glyphs.

- [ ] **Step 2: Generate the guide PDF**

Run:

```bash
python3 tmp/presentation/applepie-final-5min/build-guide.py
```

Expected: a non-empty guide PDF with 11 pages.

- [ ] **Step 3: Validate guide text content**

Run:

```bash
python3 - <<'PY'
from pypdf import PdfReader
path = 'docs/presentation/ApplePie-Foundation-Final-5min-Guide.pdf'
reader = PdfReader(path)
assert len(reader.pages) == 11, len(reader.pages)
text = '\n'.join(page.extract_text() or '' for page in reader.pages)
for phrase in [
    '정말 쓸 만한 앱은 어떻게 탄생할까?',
    '가까우면 정말 방문한 것일까?',
    '테스트가 통과했는데, 화면은 틀렸다',
    '사용자 문제',
    '발표 대본',
]:
    assert phrase in text, phrase
print('guide text and page count verified')
PY
```

Expected: `guide text and page count verified`.

- [ ] **Step 4: Render and inspect all guide pages**

Run:

```bash
pdftoppm -png -r 144 \
  docs/presentation/ApplePie-Foundation-Final-5min-Guide.pdf \
  tmp/presentation/applepie-final-5min/rendered/guide-page
```

Inspect every page for Korean glyphs, readable slide preview, clipped source paths, balanced margins, page numbering, and consistent section headings.

- [ ] **Step 5: Commit the guide PDF**

```bash
git add docs/presentation/ApplePie-Foundation-Final-5min-Guide.pdf
git commit -m "docs: add ApplePie final presentation guide"
```

---

### Task 6: 최종 통합 QA 및 전달

**Files:**
- Verify: `docs/presentation/ApplePie-Foundation-Final-5min.pptx`
- Verify: `docs/presentation/ApplePie-Foundation-Final-5min.pdf`
- Verify: `docs/presentation/ApplePie-Foundation-Final-5min-Guide.pdf`

**Interfaces:**
- Consumes: Tasks 3–5 final outputs
- Produces: verified, user-deliverable three-file presentation package

- [ ] **Step 1: Verify final files and sizes**

Run:

```bash
for f in \
  docs/presentation/ApplePie-Foundation-Final-5min.pptx \
  docs/presentation/ApplePie-Foundation-Final-5min.pdf \
  docs/presentation/ApplePie-Foundation-Final-5min-Guide.pdf; do
  test -s "$f"
  file "$f"
  ls -lh "$f"
done
```

Expected: all three files are non-empty and identified as the correct file type.

- [ ] **Step 2: Re-run presentation overflow and PDF page checks**

Run:

```bash
python3 "$SKILL_DIR/container_tools/slides_test.py" \
  docs/presentation/ApplePie-Foundation-Final-5min.pptx
pdfinfo docs/presentation/ApplePie-Foundation-Final-5min.pdf | rg 'Pages:.*9'
pdfinfo docs/presentation/ApplePie-Foundation-Final-5min-Guide.pdf | rg 'Pages:.*11'
```

Expected: no overflow and exact page counts.

- [ ] **Step 3: Check for placeholders and unsupported claims**

Extract visible text from PPTX/PDF and require no matches for:

```text
TBD
TODO
Lorem ipsum
친밀감이 향상됐다
모든 실기기 검증 완료
```

Expected: zero matches.

- [ ] **Step 4: Verify repository scope**

Run:

```bash
git status --short
git log --oneline -5
```

Expected: final presentation outputs are committed; user-owned pre-existing untracked Miro assets remain untouched.

- [ ] **Step 5: Deliver with exact output citations**

The final response must cite each final artifact once and summarize:

```text
PPTX: editable 9-slide deck with speaker notes
PDF: audience-facing 5-minute deck
Guide PDF: 11-page reconstruction and rehearsal guide
Verification: page counts, overflow, rendered visual inspection, fresh test/build evidence
```

