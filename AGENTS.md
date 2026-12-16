# AGENTS.md

## 스킬 frontmatter

- 이 저장소의 스킬은 Claude Code와 Codex가 함께 읽는다. 스킬이 하는 일과 발동 조건은 모두 `description`에 쓴다.
- `when_to_use` 필드는 쓰지 않는다. Claude Code는 이 필드를 스킬 목록에서 `description` 뒤에 붙여 보여 주지만, Codex의 스킬 목록에는 `name`과 `description`만 들어가므로 Codex는 이 발동 조건을 보지 못한다.
- `description`은 1,024자를 넘을 수 없다. 설치된 스킬이 많으면 Codex가 설명을 줄이므로, 핵심 용도와 발동 문구를 앞에 둔다.

## 스킬 길이

- 스킬은 최대한 짧게 유지한다.
- 스킬을 고치면 Sonnet과 Opus 서브에이전트에게 작업 트리의 `SKILL.md` 경로를 주고 짧은 작업 요청으로 실제 결과물을 만들게 한다. `Skill` 도구는 설치된 이전 사본을 읽는다. 가장 짧은 문구로도 원하는 품질이 나오면 성공이고, 실패한 곳에만 문장을 더한다.
