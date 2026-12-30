# kargnas/skills

제가 [Claude Code](https://docs.anthropic.com/en/docs/claude-code), Codex,
[OpenCode](https://opencode.ai)에서 사용하고 있는 스킬들 중 일부를 발췌하여 올렸습니다.

각 스킬은 표준 에이전트 스킬 구조인 `skills/<이름>/SKILL.md` 형태로 독립되어 있습니다.

## 전체 스킬 설치

[`npx skills`](https://github.com/vercel-labs/skills)로 모든 스킬을 한 번에 설치합니다.

```bash
npx -y skills add kargnas/skills --skill '*'
```

설치 대상을 직접 선택하려면 다음 명령을 사용합니다.

```bash
npx -y skills add kargnas/skills
```

전역 설치가 필요하면 원하는 명령 끝에 `--global`을 붙입니다.

## 개별 스킬 설치

### `ai-ready`

프로젝트를 분석해 `AGENTS.md`, 디버깅·테스트 환경, CI, 문서를 정비합니다.

```bash
npx -y skills add kargnas/skills --skill ai-ready
```

### `vscode-ready`

프로젝트 기술 스택에 맞는 VS Code/Cursor 실행, 디버그, 작업, 설정 파일을 구성합니다.

```bash
npx -y skills add kargnas/skills --skill vscode-ready
```

### `skill-manager`

스킬의 수정, 병합, 분리, 구조 정리, 외부 스킬 가져오기를 관리합니다. 스킬에 적힌 모델 ID는 실행할 때마다 models.dev에서 조회해 낡은 모델과 최신 대체 모델을 찾습니다.

```bash
npx -y skills add kargnas/skills --skill skill-manager
```

### `skill-prompter`

스킬 단계가 누락되지 않도록 RFC 2119 표현, 명시적 도구, 검증 절차, 이름과 설명을 다듬습니다.

```bash
npx -y skills add kargnas/skills --skill skill-prompter
```

### `humanizer-kill-gpt`

영어와 한국어 글에서 반복되는 GPT·LLM 특유의 문장 구조, 번역체, 과잉 설명을 제거합니다. 커뮤니티 글과 댓글에서는 문장마다 찍은 마침표도 정리합니다.

```bash
npx -y skills add kargnas/skills --skill humanizer-kill-gpt
```

### `git-lore`

커밋 메시지에 변경의 목적, 밖에서 보이는 변화, 결정과 결정한 사람, 버린 대안, 남은 일을 Git trailer로 기록합니다. 코드를 고치기 전에 이전 결정을 조회하고, 브랜치의 결정을 PR 설명으로 요약하며, 프로젝트 또는 전역 에이전트 지침에 Lore 형식을 설정합니다. 대화 원문은 커밋에 넣지 않습니다.

```bash
npx -y skills add kargnas/skills --skill git-lore
```

### `minimal-patch-with-subagents`

버그 수정 위치를 병렬 서브에이전트들이 독립적으로 토론·투표해, 편집 전에 가장 위험이 낮은 최소 패치를 선택합니다.

```bash
npx -y skills add kargnas/skills --skill minimal-patch-with-subagents
```

### `ui-buffet`

구현 전에 9가지 UI/UX 시안을 비교하고 고른 안을 구현합니다. 추천안, 시장 선도 서비스, 글로벌 표준, 관습을 벗어난 안, 반대 입장에서 만든 안에 한국·중국·일본 관점을 하나씩 더합니다. 세 나라의 시안은 같은 사용자와 과업, 데이터를 기준으로 현지 서비스의 설계 관행만 가져오고, 화면 문구는 다른 시안처럼 모두 사용자의 언어로 씁니다. 지원 언어에 따라 배치를 바꾸는 편이 나으면 사용자 언어의 목업 옆에 같은 화면 폭으로 그 배치를 보여 주며, 이 목업만 다른 언어로 씁니다. 마지막 안은 사전 조건을 모르는 독립 에이전트가 만듭니다. 기본으로는 에이전트가 모든 시안을 직접 정하고 그립니다. 사용자나 에이전트 지침이 Lite 모드를 요청하면 시안마다 서브에이전트 하나가 맡아 시안을 정하고 모두 동시에 그립니다. 이때 같은 방식의 시안이 세 쌍 이상 나오면, 에이전트가 혼자 정하고 그린 화면을 하나 더 볼지 제안합니다. 각 시안에는 주요 작업의 클릭·입력 수를 표시하고, 독립 에이전트 안을 제외한 시안에는 사용자가 그 과정에서 이용할 이유가 있을 때 성장 기능을 제안합니다.

여러 UI/UX 선택지를 요청하거나 구현 전에 디자인을 함께 고민하려는 요청에서 스스로 활성화되며, 이때는 실행할지 한 번 먼저 묻습니다. 스킬 이름으로 직접 호출하면 묻지 않고 바로 실행합니다.

컨셉은 내장된 로컬 서버로 브라우저에 보여 주며, 새 화면을 올리면 열린 탭이 바로 바뀝니다. 같은 페이지에 질문도 함께 넣을 수 있습니다. 사용자가 고르는 동안 에이전트는 턴을 끝내므로, 대화창으로 답해도 됩니다. Claude Code와 T3 Code에서는 답을 고르고 맨 아래 버튼을 누르면 백그라운드 대기 프로세스가 에이전트를 깨워 이어서 작업하게 합니다. 그 밖의 환경에서는 답을 보냈다고 대화창에 알려 주세요. 비교 목적에 따라 카드, 나란히 놓은 목업, 실제 화면 크기의 프리뷰를 사용합니다. 레이아웃은 와이어프레임으로, 시각적 완성도는 목업으로 비교하며, 두 방식 모두 프로젝트의 디자인 토큰을 그대로 사용합니다. 아래는 "챔피언 상세 페이지의 카운터 섹션에 티어 필터, 아이템 툴팁, 캐싱을 넣고 싶다"는 요청의 카드형 프리뷰 예시입니다.

![챔피언 상대 전적을 네 가지 방식으로 보여 주는 시안 카드](docs/ui-buffet-concepts.png)

서버는 Orca 같은 로컬 프록시나 Tailscale을 거쳐도 세션 키로 실시간 연결을 인증합니다. 처음 열 때는 `?key=…`가 포함된 주소를 사용합니다. 실행과 연결 확인 방법은 [브라우저 미리보기 가이드](skills/ui-buffet/references/visual-companion.md)를 참고하세요.

```bash
npx -y skills add kargnas/skills --skill ui-buffet
```

### `design-minimal`

디자인 시스템이 없는 프로젝트의 프론트엔드 기본값입니다. 앱 화면과 단독 HTML 리포트 페이지가 같은 디자인을 쓰도록, 공통 규칙은 `SKILL.md`에 두고 용도별 규칙은 `app.md`와 `report.md`로 나눴습니다. 앱 화면에만 필요한 세부 파일은 `app/` 폴더에, 리포트 옵션과 발언자 사진 규칙은 `report/` 폴더에 있습니다. 공통 규칙에는 최신 shadcn/ui(Base UI, Mira 프리셋)와 Tailwind CSS v4 명명 규칙에 맞춘 테마 토큰, 타입·밀도 스케일, 상태 색, 컨테이너 쿼리 기반 반응형 규칙, 접근성 기준이 들어 있습니다. 기기별로 생기기 쉬운 실수를 막는 규칙도 있습니다. iOS 입력란 확대, 스크롤바·긴 문자열·그리드가 만드는 가로 스크롤, 노치 영역, 터치 노트북, 다크 모드의 기본 컨트롤 색, Windows 고대비 모드를 다룹니다.

앱 화면 규칙은 URL 라우팅, 영역별 비동기 로딩, 테마·언어 기본값, UX 법칙과 CSS 전환 패턴 32개를 담았습니다. 터치 기기에서는 화면의 성격에 맞춰 두 방식 가운데 하나를 고르게 합니다. 하나는 컨트롤을 한 단계 키우고 보이지 않는 영역으로 터치 범위를 44px까지 넓히는 방식이고, 다른 하나는 주요 동작을 56px 하단 바로 옮기는 방식입니다. 배지, 대화상자, 버튼, 내비게이션, 선택 컨트롤, 날짜·시간 선택, 폼, 목록, 빈 화면에 적용하는 컴포넌트별 정책과 UI 문구 규칙도 들어 있으며, 한국어 UI에만 해당하는 규칙은 따로 표시했습니다. 화면의 설명을 문장으로 풀어 쓰는 대신 UI 장치로 전하는 규칙도 있습니다. 기본값은 컨트롤과 placeholder로, 우선순위는 화살표로 이은 칩으로, 아이콘과 상태 표시의 뜻은 툴팁으로, 항목에 할 수 있는 동작은 우클릭 메뉴와 `…` 메뉴로 보여 주고, 오류와 한도는 일어났을 때 그 자리에 보여 줍니다. 화면에 남기는 글은 한 문장에 한 가지 사실만 담습니다. 목록의 항목을 체크해 한꺼번에 처리하는 화면 규칙도 있습니다. 아무 항목도 체크하지 않았을 때는 항목이 일반 링크처럼 동작해서 ⌘-click(Windows와 Linux에서는 Ctrl-click)으로 새 탭이 열립니다. 항목을 하나라도 체크한 뒤에는 ⌘/Ctrl-click으로 항목을 체크하거나 해제하고, Shift-click으로 범위를 체크합니다. 체크한 항목을 우클릭하면 체크한 항목 전체에 적용되는 메뉴가 열리고, 터치 기기에서는 길게 눌러 체크합니다. 설정 화면 표준도 있습니다. 폰과 PC가 같은 컴포넌트를 쓰고 넓으면 카테고리 목록과 설정을 나란히, 좁으면 한 단계씩 보여 주며, 맨 위에 검색이 있습니다. 바뀐 설정마다 `Modified` 표시와 기본값으로 되돌리는 버튼을 두고, 되돌리기는 설정 하나씩 Undo와 함께 바로 적용합니다. Tailwind CSS v3나 이전 토큰 이름을 쓰는 프로젝트를 위한 대응표도 함께 제공합니다. 리뷰 모드에서는 Vercel Web Interface Guidelines와 함께 `file:line` 형식으로 지적합니다.

리포트 페이지 규칙은 조사 결과, 분석, 검토·결정 문서를 사람이 읽는 HTML 파일 하나로 만들 때 적용합니다. shadcn이나 Tailwind 없이 같은 테마 토큰을 일반 CSS로 선언하는 방법, 작업에 참여하지 않은 독자가 한 번 읽고 이해하도록 섹션 구조를 내용에 맞게 추론하는 원칙, 핵심 수치·막대·꺾은선 차트·타임라인·단계·노드 그래프·선택지 카드·표·배지·인용·의견·UI 스케치·그림·강조 상자 블록의 모양, 넘치는 표·코드 블록·노드 그래프의 시각 단서(잘린 쪽 페이드·한 번 밀어 보여 주기·노드 그래프 미니맵), 기록과 발언과 추론을 구분하는 문구 규칙, 전달하기 전에 화면을 확인하는 절차를 담았습니다.

리포트는 글로 풀어 쓰기 전에 그려서 보여 줍니다. 내용의 종류마다 쓸 블록을 표로 정했습니다. 비교하는 양은 막대로, 시간에 따라 바뀌는 값은 꺾은선 차트로, 독자가 고를 선택지는 선택지 카드로, 한 줄로 이어지는 단계는 화살표로 이은 칩으로, 사람의 의견은 얼굴 프로필과 말풍선으로, 상태는 아이콘이 든 배지로, 화면 변경은 그 화면을 그린 UI 스케치로, 놓치면 안 되는 한 문장은 강조 상자로 보여 줍니다. 같은 값을 여러 경우로 견줄 때는 같은 작은 그림을 경우마다 나란히 반복하고, 두 기준 위의 위치나 주고받는 순서나 갈라지고 합쳐지는 양은 사분면·시퀀스·흐름 폭 도표로 그립니다. 그림 하나는 요점 하나만 담고, 첫 섹션은 결론이나 요청하는 결정을 블록으로 보여 줍니다. 모든 섹션에 블록이 하나 이상 들어가고, 블록 사이의 글은 세 문장 이내의 문단 하나나 목록 하나를 넘지 않습니다. 중요도는 글자 크기, 굵기, 색으로 구분합니다. 한국과 일본 문서처럼 크기 차이는 작게 두고 굵기와 색으로 차이를 냅니다. 제목, 섹션의 요점, 소제목, 핵심 어구, 본문, 보조 정보로 단계를 나누고, 섹션마다 핵심 어구 몇 개만 굵게 표시하며 그중 일부에만 색을 입힙니다. 색은 뜻을 나타냅니다. 추천하거나 고르거나 새로 생긴 항목에는 `primary`를, 섹션의 핵심 어구에는 강조색을, 상태에는 상태 색을, 차트의 둘째와 셋째 계열에는 보조 색 두 개를 쓰고, 색과 함께 모양이나 글자도 다르게 합니다. 모션은 순서, 양, 방향, 변화를 보여 줄 수 있는 블록마다 넣습니다. 블록이 처음 화면에 들어올 때 막대와 선이 자라고 단계와 화살표가 순서대로 나타나며, 그래프에 포인터를 올리면 화살표를 따라 점선이 흐름 방향으로 움직입니다. 단계마다 설명이 있는 과정에는 이전·재생·다음 버튼을 달아 한 단계씩 넘겨 봅니다. 숫자는 세어 올리지 않고, 스크립트가 없거나 모션 줄이기를 켰거나 인쇄할 때는 완성된 모습을 보여 줍니다.

사람의 말을 인용할 때는 인용 앞과 의견 블록의 얼굴 자리에 항상 그 사람의 작은 원형 사진을 넣습니다. 사진은 파일 안에 한 번씩만 넣고, 사진을 구할 수 없는 사람에게는 사람 아이콘을 씁니다.

리포트 페이지에는 선택 규칙도 있습니다. 내용에 해당하는 옵션이 있으면 페이지를 만들기 전에 체크박스로 묻고, 체크한 옵션만 적용합니다. 체크박스마다 그 옵션이 이 페이지에 넣을 내용을 실제 예시로 보여 줍니다. 페이지 구조를 정하는 옵션 네 개는 추천으로 표시하며 규칙이 `report.md`에 있습니다. 나머지 옵션은 `report/options/` 폴더에 하나당 파일 하나로 들어 있고, 체크한 옵션의 파일만 읽습니다.

- 머리 정보(추천): 제목 아래에 기준 시각, 조사한 범위, 읽은 자료를 적습니다.
- 목차(추천): 섹션이 다섯 개 이상이면 섹션 제목을 링크로 한 줄에 나열합니다.
- 결론 먼저(추천): 결론이나 지금 할 일로 시작하고, 섹션 제목에 그 섹션의 요점을 씁니다. 요청이나 다른 지시가 구조를 정하면 묻지 않습니다.
- 노드 그래프(추천): 서로 막거나 이어지는 항목과, 다른 부분을 바꾸거나 다른 결정을 여는 선택지를 노드 그래프로 그립니다. 선택지는 결정에서 갈라지는 노드가 되고, 독자는 그 노드를 눌러 고릅니다. 처음에는 추천 선택지가 골라져 있습니다. 한 줄로 이어지는 사슬은 목록이나 타임라인으로, 소속만 나타내는 계층은 중첩 목록이나 표로 두며, 자료에 적힌 연결만 셉니다.
- 인라인 번역: 다른 언어로 된 인용을 페이지 언어로 번역해 본문에 두고, 원문은 마우스 오버, 키보드 포커스, 탭으로 여는 툴팁과 인쇄본에 둡니다.

```bash
npx -y skills add kargnas/skills --skill design-minimal
```

### `design-native-mac-magpie`

Mac 앱이 네이티브 macOS 앱처럼 보이고 동작하게 만드는 디자인 규칙입니다. 오픈소스 데스크톱 앱 [magpie](https://github.com/yetone/magpie)의 GUI 규칙 가운데 어느 Mac 앱에나 통하는 것만 골라 R1–R33 번호를 붙였습니다. magpie는 사용자 신고가 있을 때마다 규칙을 하나씩 쓰고 테스트로 고정해 온 앱입니다. 나머지 세 규칙은 magpie에서 온 것이 아닙니다. 입력 창 편집 단축키 규칙(R34)은 macOS 기본 동작에서 가져왔고, 화면의 설명을 글 대신 컨트롤로 전하는 규칙(R35, R36)은 설명 글이 길게 붙은 화면에 대한 사용자 신고에서 나왔습니다. SwiftUI/AppKit 앱과 WebView 앱(Tauri, Wails, Electron)을 모두 다루고, GPUI처럼 컨트롤을 직접 그리는 앱에는 SwiftUI/AppKit 쪽 규칙을 적용합니다. 프로젝트 파일을 보고 둘 중 어느 쪽인지 정한 뒤, 그쪽 안내서(`guides/swiftui.md`, `guides/webview.md`)의 구현 방법을 따릅니다.

규칙은 다음을 다룹니다.

- 커서: 컨트롤은 화살표, 손 모양은 링크에만 씁니다.
- 선택: 내용은 선택하고 복사할 수 있고, 컨트롤은 선택되지 않습니다.
- 입력 창: ⌘↑, ⌘⌫, ⌥← 같은 macOS 편집 단축키가 모두 동작하고, 한글을 조합하는 중에도 글자가 깨지지 않습니다.
- 값 고르기: 웹 `<select>` 대신 팝업 버튼과 메뉴를 씁니다.
- 글자 크기: AppKit에서 직접 잰 macOS 크기를 씁니다.
- 설정 화면: 시스템 설정 방식의 설정 행과 Off/On 순서를 따릅니다.
- 설명: 기본값, 형식, 우선순위, 할 수 있는 동작을 문장 대신 placeholder, 칩, 툴팁, 우클릭 메뉴로 보여 주고, 남기는 글은 한 문장에 한 가지 사실만 담습니다.
- 스크롤: 클릭, 입력, 데이터 도착이 스크롤 위치를 움직이지 않습니다.
- 상태와 색: 상태는 색이 아니라 모양으로 구분하고, 차트 색은 색약을 고려합니다.
- 그 밖: 아이콘 정렬, 메뉴 막대 아이콘과 패널, Windows·Linux WebView의 차이

차트 색과 보조 글자색은 `scripts/check-colors.mjs`로 이웃 색 거리(ΔE)와 대비를 확인합니다. 웹사이트, 웹 앱 화면, HTML 리포트는 `design-minimal`이 맡습니다. 데스크톱 앱 창에 두 스킬이 함께 쓰이면, 테마·글꼴·커서 같은 플랫폼 규칙은 이 스킬을 따릅니다.

```bash
npx -y skills add kargnas/skills --skill design-native-mac-magpie
```

### `design-native-both-floating-window`

macOS와 Windows 데스크톱에서 플로팅 버튼과 반투명 Air-Float 플로팅 채팅 창을 만드는 설계·구현 규칙입니다. 모바일은 다루지 않습니다. 규칙과 수치는 T3 Code 포크의 플로팅 창 구현에서 가져왔고, R1–R43 번호를 붙였습니다. 프로젝트 파일을 보고 갈래(기술 무관, Electron+React, 둘 다)와 범위(버튼, 창, 버튼과 창)를 정한 뒤, 거기에 해당하는 안내서만 읽습니다.

규칙은 다음을 다룹니다.

- 창: 테두리와 그림자가 없는 투명 창 위에 섬마다 유리 표면을 깝니다. macOS에서는 `NSGlassEffectView`(Liquid Glass)와 `NSVisualEffectView`를, Windows에서는 CSS 글래스를 씁니다.
- 두 개의 창: 대화 창은 패널을 쓰지 않는 동안 다른 앱의 창 뒤로 내려가고, 입력 창은 항상 위에 남습니다. 마우스, 키보드, 메뉴는 두 창을 패널 하나처럼 다룹니다.
- 크기 조절: 여덟 방향 핸들, 깜박임 없는 위쪽 가장자리 조절, 짧은 대화에 맞춘 높이, 입력 창만 남기는 접기와 펼치기
- 플로팅 버튼: 패널을 화면 가장자리로 던지면 지름 40pt 원형 버튼으로 줄어듭니다. 던지기 물리, 클릭과 드래그의 구분, 여러 디스플레이와 Space, 상태 점, 전역 단축키를 정합니다.
- 대화 내용: 전송이 확정돼도 다시 그려지지 않는 말풍선, 새 메시지 도착 모션, 스크롤 위치 유지, 입력 창 뒤 블러, 전송을 기다리지 않는 입력
- 사이드바: 오른쪽 사이드바를 같은 창 안에 붙이고, 긴 대화에서도 100fps 이상으로 여닫습니다.
- 접근성: 투명도 줄이기, 대비 높이기, 동작 줄이기 설정을 따릅니다.

안내서는 네 개입니다. 기술과 무관한 수치, 공식, 금지 목록은 `guides/stack-agnostic.md`와 `guides/floating-button.md`에 있고, Electron+React 코드는 `guides/electron-react.md`와 `guides/floating-button-electron-react.md`에 있습니다. 일반 Mac 앱 창은 `design-native-mac-magpie`가, 모바일 앱은 `design-mobile-native`와 `design-native-android-sangrak`이, 웹 페이지는 `design-minimal`이 맡습니다.

```bash
npx -y skills add kargnas/skills --skill design-native-both-floating-window
```

### `design-native-android-sangrak`

Android 앱이 Luma에서 영감을 받은 모노크롬 디자인 시스템(단색 표면, 순수 검정 OLED 다크 모드, Pretendard 7단계 타이포, 반경 26dp 그룹 카드와 0.75dp 인셋 구분선, 행 전체 터치·TalkBack 노드, 잉크 체크 손잡이 스위치, 250dp 팝업 값 메뉴, 35dp 캡슐 버튼 알림, 상단 초록 토스트·하단 잉크 Undo 바, 언어·글꼴 배율 측정형 플로팅 캡슐 탭 바, 600dp 이상 폴더블 2-pane 레이아웃, 커밋 시점 전용 햅틱, 설정별 `Modified` 배지·초기화·Undo)을 따르게 만드는 규칙입니다. Jetpack Compose(`guides/compose.md`)와 Android Views/Hybrid(`guides/views.md`) 두 갈래를 모두 다루며, `R1–R34` 규칙 번호와 `scripts/check-colors.mjs`(WCAG 대비 + Light/Dark XML 토큰 대칭성 검사)를 제공합니다. 크로스 플랫폼 Material 3 Expressive·Apple HIG 스펙은 `design-mobile-native`, 웹·HTML 리포트는 `design-minimal`, macOS 앱은 `design-native-mac-magpie`가 맡습니다.

```bash
npx -y skills add kargnas/skills --skill design-native-android-sangrak
```

### `design-mobile-native`

네이티브 iOS·iPadOS(Liquid Glass, iOS 26–27)와 Android(Material 3 Expressive, Android 16+) 앱 화면·플로우를 설계·목업·리뷰할 때 쓰는 플랫폼 준수 가이드입니다. 정보 구조를 한 번 정한 뒤 각 플랫폼의 네이티브 컴포넌트(탭 바·툴바·내비게이션 레일·FAB·검색·시트·스낵바·로딩/빈/오류 상태·접근성·햅틱·예측 뒤로 가기·edge-to-edge)로 매핑하며, `references/`에 Apple·Google 상세 규칙, 패턴 대응표, 리뷰 체크리스트, 공식 출처 목록을 함께 둡니다.

```bash
npx -y skills add kargnas/skills --skill design-mobile-native
```

### `report-long-work`

에이전트가 끝낸 작업(마이그레이션, 전환, 정리, 긴 자율 작업)을 그 자리에 없던 사람에게 HTML 페이지 하나로 보고합니다. 페이지에는 읽는 사람이 지금 해야 할 일, 결과 수치, 바뀌기 전과 후의 구조와 작업 순서를 보여 주는 노드 그래프, 검증 결과, 파괴적 작업의 기록 이미지가 들어갑니다. 노드를 누르면 그 자리에서 바뀐 내용과 확인 방법, 근거 기록이 열립니다.

보고서는 작업하는 동안 저장한 기록으로 만듭니다. 삭제처럼 되돌릴 수 없는 작업은 `scripts/evidence.sh`로 실행해 작업 전 상태, 대상 확인, 명령, 작업 후 상태를 기록하고, `scripts/report.py`가 그 기록을 터미널 모양 이미지로 만듭니다. `report.py`는 Chrome으로 페이지를 375·800·1280px에서 라이트·다크 모드로 렌더링해 가로 스크롤, 스크립트 오류, 깨진 이미지, 잘린 그래프를 찾습니다. 채팅 채널에 붙여 넣을 이미지와 이미지를 모두 담은 HTML 파일 하나도 만듭니다. 조사 결과나 분석처럼 보고할 작업이 없는 페이지는 `design-minimal`이 맡습니다.

```bash
npx -y skills add kargnas/skills --skill report-long-work
```

### `slack-api-readonly`

Slack 사용자 토큰으로 채널, 스레드 permalink, 검색 결과를 읽기 전용으로 가져와 LLM이 읽기 좋은 마크다운 한 문서로 출력합니다. 사용자 ID를 실명으로 바꾸고 mrkdwn을 풀어 쓰며, 이모지·리액션과 타임존 표기를 유지하고 `--files`로 첨부 파일도 내려받습니다. 데스크톱에서 복사한 Slack 텍스트를 정리하는 필터도 함께 들어 있습니다.

```bash
npx -y skills add kargnas/skills --skill slack-api-readonly
```

### `oss-finder`

GitHub에서 라이브러리, 프레임워크, CLI 도구, 코드를 찾아 스타 수 대신 README를 사람이 손으로 다듬은 날짜 수(polish-days)와 그 날짜가 걸쳐 있는 개월 수(active months)로 순위를 매깁니다. 몇 주 동안 몰아서 고친 레포보다 여러 달에 걸쳐 조금씩 꾸준히 고친 레포가 위에 옵니다. 회전 PAT 풀, grep.app, Blackbird 웹 인덱스, BigQuery/GHArchive 백엔드와 코드 검색 폴백 체인을 함께 제공하며, `gh search code`가 레이트 리밋에 걸릴 때도 씁니다. 실행할 때마다 PAT 풀 설정을 먼저 확인하고, 없으면 멈춰서 설정 방법을 안내합니다. PAT 풀은 설정 파일의 PAT와 함께, gh가 `hosts.yml`에 저장해 둔 로그인 토큰(`gh-profile` 프로필 포함)도 계정마다 하나씩 씁니다.

```bash
npx -y skills add kargnas/skills --skill oss-finder
```

### `skill-finder`

작업에 맞는 설치 가능한 SKILL.md 스킬 패키지를 `npx skills` 마켓플레이스와 GitHub 전체 스윕에서 찾아, 스타나 설치 수가 아니라 실제 사람이 반복 수정한 날짜 수(semantic polish-days), 그 수정이 몇 개월에 걸쳐 꾸준히 이어졌는지, 내용 깊이로 순위를 매깁니다. GitHub 검색은 `oss-finder`에 위임하므로 두 스킬을 같은 디렉터리에 함께 설치해야 합니다.

```bash
npx -y skills add kargnas/skills --skill skill-finder oss-finder
```

## Claude Code 플러그인으로 설치

Claude Code에서는 이 저장소를 플러그인 마켓플레이스로 추가할 수도 있습니다.

```text
/plugin marketplace add kargnas/skills
```

```text
/plugin install kargnas-skills@kargnas-plugins
```

## Codex 플러그인으로 설치

Codex CLI 0.146.0 이상이 필요합니다. Codex는 `.agents/plugins/marketplace.json`을 먼저 읽으며, 이 파일은 `npm run version:sync`가 `.claude-plugin/` 매니페스트에서 자동 생성합니다.

```bash
codex plugin marketplace add kargnas/skills
```

```bash
codex plugin add kargnas-skills@kargnas-plugins
```

## 스킬 목록

| 스킬 | 용도 |
| --- | --- |
| [`ai-ready`](skills/ai-ready/) | 프로젝트를 AI 에이전트가 작업하기 쉬운 구조로 정비 |
| [`vscode-ready`](skills/vscode-ready/) | VS Code/Cursor의 실행·디버그·작업 설정 생성 |
| [`skill-manager`](skills/skill-manager/) | 스킬 구조 정리, 병합, 외부 스킬 가져오기 |
| [`skill-prompter`](skills/skill-prompter/) | 스킬 지시문의 실행 준수율과 트리거 문구 개선 |
| [`humanizer-kill-gpt`](skills/humanizer-kill-gpt/) | 영어·한국어 글의 GPT·LLM 문체 흔적 제거 |
| [`git-lore`](skills/git-lore/) | Captures, queries, and configures decision context in native Git trailers |
| [`minimal-patch-with-subagents`](skills/minimal-patch-with-subagents/) | 병렬 서브에이전트 토론으로 확정된 버그의 최소·최저위험 패치 선택 |
| [`ui-buffet`](skills/ui-buffet/) | Previews several UI/UX design concepts in the browser and builds the pick |
| [`design-minimal`](skills/design-minimal/) | shadcn/ui·Tailwind CSS v4 기반 디자인 시스템 기본값, 컨테이너 기반 반응형 규칙, 영역별 비동기 로딩, 적용형 UX 법칙, 컴포넌트별 정책, 설정 화면 표준, 설명을 글 대신 UI 장치로 전하는 규칙, UI 문구 규칙, CSS 전환 패턴 32개, 같은 디자인을 쓰고 내용을 글보다 차트·그림·아이콘으로 보여 주는 HTML 리포트 페이지 규칙 |
| [`design-native-mac-magpie`](skills/design-native-mac-magpie/) | magpie의 GUI 규칙에서 가져온 네이티브 macOS 앱 디자인 규칙(SwiftUI/AppKit, Tauri·Wails·Electron WebView), 차트 색·글자 대비 확인 스크립트 |
| [`design-native-both-floating-window`](skills/design-native-both-floating-window/) | macOS·Windows 데스크톱의 플로팅 버튼과 반투명 Air-Float 플로팅 채팅 창 규칙(Liquid Glass·CSS 글래스, 대화 창과 입력 창 분리, 깜박임 없는 크기 조절, 던져서 버튼으로 줄이기, 스크롤·말풍선 안정성, 사이드바), 기술 무관 안내서와 Electron+React 안내서 |
| [`design-native-android-sangrak`](skills/design-native-android-sangrak/) | Luma 기반 모노크롬 네이티브 Android 앱 디자인 규칙(Jetpack Compose, Android Views/Hybrid), 26dp 그룹 카드·폴더블 2-pane·커밋 햅틱·설정별 초기화·WCAG 대비 및 Light/Dark 토큰 검사 스크립트 |
| [`design-mobile-native`](skills/design-mobile-native/) | 네이티브 iPhone·iPad(Liquid Glass)·Android(Material 3 Expressive) 앱 화면·플로우 설계 및 HIG/Material 준수 리뷰 가이드 |
| [`report-long-work`](skills/report-long-work/) | 에이전트가 끝낸 작업을 노드 그래프, 검증 결과, 파괴적 작업 기록 이미지가 담긴 HTML 페이지로 보고 |
| [`slack-api-readonly`](skills/slack-api-readonly/) | Slack 채널·스레드·검색 결과를 읽기 전용 Web API로 가져와 LLM용 마크다운으로 변환 |
| [`oss-finder`](skills/oss-finder/) | GitHub 레포·코드를 찾아 polish-days와 수정이 이어진 개월 수로 순위화하는 검색 백엔드 툴킷 |
| [`skill-finder`](skills/skill-finder/) | 설치 가능한 SKILL.md 스킬을 마켓플레이스와 GitHub에서 찾아 semantic polish-days와 수정이 이어진 개월 수로 순위화 |

## 라이선스

[PolyForm Noncommercial 1.0.0](LICENSE)에 따라 개인, 연구 및 기타 비상업적
용도로 무료 사용할 수 있습니다. 상업적 이용에는 저자의 별도 허가가 필요합니다.
