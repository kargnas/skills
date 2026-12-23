# Korean-surface GPT tells (Pass B catalog)

Run this catalog on Korean text, native or translated. It says what to remove. `natural-korean-patterns.md` says what to write instead.

## B1. Non-native Korean

These machine-translated structures sound immediately unnatural to native speakers.

| GPT expression | Problem | Natural direction |
|---|---|---|
| `<English word> 계열 <English word>` | Mixes English terms through the vague noun `계열` | Translate the relationship or use `~ 종류의` |
| `A 없음은 B를 proxy로 봤습` | Non-native nominalization and case marking | `A가 없어서 B를 대신 봤음` |
| `흐름 안에서` | Habitual insertion in an unnatural position | Delete it, or use `~ 과정에서` / `~ 중에` |
| `...은 받지 않겠습니다` | Needlessly hard and imperious | Use `~는 어렵습니다` or `~는 수용하기 힘듭니다` as context requires |
| `다른 분들 평가서에 보면...` | Non-native `-서에 보면` construction | `다른 분들의 평가를 보면` |

## B2. Grammatically valid but GPT-shaped Korean

| GPT expression | Problem | Natural direction |
|---|---|---|
| Repeated topic-marker forms such as `...에서는`, `...보다는`, `...으로는` | Translationese topic marking | Rebuild the sentence and remove unnecessary `는` forms |
| `...으로는 ...지만, ...지는 않았습니다` | Double reservation | Assert once or hedge once |
| `-로 봤습니다`, `...로 봅니다`, `...로 보지 않고`, `-라고 봅니다` | Translated judgment frame | A direct assertion, `~라고 판단했습니다`, or `~라고 생각합니다` |
| `~가 자연스럽게/잘/딱 맞습니다` as a suitability claim | Literal "is a fit" construction | `~가 제격입니다`, `~면 됩니다`, `~로 가면 됩니다` |
| `...정도로 넓혀도 N건 수준이라` | Stacks `정도` and `수준` | State the number directly |
| `넓히다`, `좁히다` for abstract scope | Overused metaphor | `늘리다/줄이다`, `확대하다/축소하다` |
| `열다`, `닫다`, `굴리다` for discussions or businesses | Overused physical metaphor | `시작하다`, `마무리하다`, `정리하다`, `다루다` |
| `두께`, `두텁다` for abstract data, relationships, or experience | Literal "depth/thickness" metaphor | Use `양`, `깊이`, or explain what accumulated |
| `척추`, `등뼈` for a business or system | Literal body metaphor | `근간`, `뼈대`, `토대`, `기반` |
| `-지는 않았습니다` | Unnecessary reservation | End with a direct assertion |
| `-쪽`, `-쪽으로`, `-쪽입니다`, `...쪽이었고` | Padding | Delete it, or use `~로`, `~였고` |
| `~한 거 맞음` as self-confirmation | The speaker re-confirms their own statement | Delete the confirmation tail |
| `니 말이 맞음`, `말씀이 맞습니다`, `말씀하신 대로` as an opener | Reflexive agreement and flattery | Start with the evidence or the answer |
| `하나로 묶다` | Overused abstraction | `합치다`, `한데 모으다` |
| `그 위에서`, `... 위에서`, `토대/기반 위에 세우다` with an abstract object | Physical positioning attached to an abstraction | `~를 바탕으로`, `~에서 출발하다`, `그 다음에` |
| `다투다` in neutral competition contexts | Overused dramatic verb | `겨루다`, `경쟁하다`, `부딪히다` |
| `그 지점은` | Habitual abstraction | `그 부분은` |
| `-하고자 합니다` | Stiff intention form | `제안드립니다`, `말씀드립니다` |
| `~기가 쉽지 않은 상황입니다`, `~상황입니다` | Adds a padded situation noun | State the difficulty with a verb |
| `~점도 충분히 이해하고 있습니다` | Scripted empathy padding | Use brief, context-specific empathy only when needed |
| `가능한 범위 안에서` | Stock phrase | `가능한 선에서`, `가능한 선까지` |
| `박하게` with estimates or offers | Often sounds forced | Use `낮게` or explain the decision |
| Six or more nouns in a list | Exhaustive cataloging | Keep three or four representative items |
| `~게 아니라 ~니다` | Negative parallelism preserved in Korean | Split it or state the positive claim directly |
| `레이어` for abstract capabilities | Literal "layer" metaphor | Explain the capability, use `기능`, or delete it |
| `해자` in ordinary business prose | Literal "moat" jargon | Explain the barrier directly |
| `실측` for measured things | Overused expression | `측정된`, `경험한`, `실제로`, `데이터상` |
| `묶이다`, `~에 묶입니다` as "bound to" | Literal English mapping | `~를 벗어나지 못하다`, `~ 안에서만 돌아가다` |
| A full root-cause analysis in response to a one-line status question | Over-explanation is itself an AI tell | Answer `지금은 정상`, `재현 안 됨`; explain only when asked |

## B3. Corporate softeners inserted without need

Delete ceremonial padding that was absent from the source:

- `부탁드립니다`, `양해 부탁드립니다`
- `미리 감사합니다`, `감사합니다 (미리)`
- `말씀 드리고 싶었습니다`
- `혹시 괜찮으시다면`

Keep one polite marker only when the context genuinely requires it.

## B4. Hedging adverbs

Check `아마`, `혹시`, `어쩌면`, `다소`, and `충분히`. Remove them when the source makes a direct claim. Preserve one only when the uncertainty is real.

## B5. AI-slop and robotic markers

| Marker | Problem | Alternative |
|---|---|---|
| `·` | Machine-generated visual texture | Comma, line break, or `와/과` |
| Honorifics applied to objects | Incorrect elevation | Use the ordinary verb form |
| `-십시오` | Mechanical register | `-세요` |
| Sentence-final `-니까` in a question | Awkward ending | `-나요?` when appropriate |
| `당신` | Translated second person | Use a name, handle, or omit the pronoun |
| `-합시다` | Mechanical suggestion | `-하면 좋겠습니다`, `-해주세요`, `어떻게 생각하세요?` |
| A period after every sentence of a community post, comment, or chat message | People type one mostly between two sentences on one line, out of habit, or on purpose for weight, and rarely notice it. The last sentence usually has none | Drop the period after the last sentence and after each sentence that ends its line. Keep periods between sentences on one line, and in a curt reply such as `알겠음.` |

## B6. Artificial narrative structure

These patterns are structurally theatrical even when each word is grammatical.

- **Narrative verbs for plain facts:** Replace unnecessary `들어갑니다`, `나갑니다`, and `넘어갑니다` with `시작합니다`, `추가됩니다`, or a direct state. Example: `신제품은 7월입니다`, `그다음은 이 제품군 밖입니다`.
- **Physical motion assigned to abstract actors:** Replace `저희 도구는 작업 안에서 움직입니다` with the actual meaning, such as `저희 도구는 작업 중에 실시간으로 함께 작동합니다`.
- **Dramatic subject reveal:** Put the subject before the judgment. Replace `그중 제일 잘한 건 인정합니다. 제품 X는...` with `그중 제품 X는 솔직히 잘 만들었습니다`.
- **Dropped object particles:** Restore `을/를` when headline-style omission makes the sentence sound generated: `보이스 라인업을 준비 중입니다`.
- **Count line above a list:** Delete a line that announces how many items follow, such as `두 개만 물어봄` or `세 가지 여쭤봅니다` above a numbered list. The numbers already show the count. Fold two or three short items into one sentence, or keep a lead-in without the number in the post's own speech level, such as `궁금한 거` or `여쭤볼 게 있어요`.

## B7. Defensive echoing

Do not delay a new answer by repeating the user's premise or defending the previous answer.

- **Echoing the user:** Delete openers such as `말씀하신 대로 ~라면` and answer directly.
- **Re-explaining the previous answer:** Remove the defense and address the new question. If context acknowledgment is necessary, keep it to one short clause.
