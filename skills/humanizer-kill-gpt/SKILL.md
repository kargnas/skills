---
name: humanizer-kill-gpt
description: "Runs a cross-language cleanup for writing tells shared by large frontier LLMs, not only GPT: English source constructs that survive other language translation and language-surface translationese. Use only when the user asks to remove AI/GPT tells from text (de-GPT, GPT 티, AI 티, 번역체 GPT, 자폐 말투 — colloquial shorthand for rigid or over-complete model prose, not a claim about autism)."
---

# Humanizer: Kill GPT Tells

When starting, let the user know in one line that this skill is being used.

Remove the writing tells that large frontier LLMs share, not only GPT, from English and Korean text. Most tells in translated Korean start as an English construct, so Pass A fixes the English construct and Pass B fixes the Korean surface.

`자폐 말투` is users' shorthand for rigid or over-complete model prose. MUST NOT link these patterns to autism or autistic people.

## Procedure

- The input is the text in the conversation, or the file the user names, read to its end. If there is neither, ask for it in one short question and wait.
- `{SKILL_DIR}` is the absolute directory of this file.
- MUST NOT send the text to an external rewriting model. MUST NOT write any file, temporary files included, unless the user asked for an in-place edit.

### Step 1 [S1]: Pick the route and read its files

| Situation | Route | Read to the end |
|---|---|---|
| English that stays English | `A` | [guides/english-source-constructs.md](guides/english-source-constructs.md) |
| Korean written natively | `B` | [guides/korean-surface-tells.md](guides/korean-surface-tells.md) and [guides/natural-korean-patterns.md](guides/natural-korean-patterns.md) |
| Korean translated from English, or English bound for Korean readers | `A+B` | All three guides above |
| Guidance on how a model should speak, not an edit of a text | `DIRECTIVE` | [references/generative-speaking-directive.md](references/generative-speaking-directive.md) |

For `DIRECTIVE`, answer with the directive from that file and one short rationale, and skip the other steps.

**VERIFY**: Every file in the row was read. If one is missing, name it in the answer.

### Step 2 [S2]: List the findings

Compare the text with every section of the loaded catalogs before rewriting anything. Write one row per flagged span. When several categories hit the same span, combine them in that row.

```text
| Original line | Pass/category | Why it reads as model-written | Proposed replacement |
```

For English bound for Korean, also flag each sentence whose literal translation would bring back a Pass B tell, and name both the English construct and that Korean tell.

**VERIFY**: Every row has a concrete replacement that follows the preservation rules and adds no other cataloged tell.

### Step 3 [S3]: Edit the text

| Condition | Action |
|---|---|
| The user asked for review, findings, or a diff only | Keep the source unchanged. The table is the proposed diff |
| There are findings | Apply every replacement to the full text |
| There are no findings | Answer `Route: {ROUTE}` and `GPT/frontier-model tells: none`, and stop |

**VERIFY**: Exactly one row was applied.

### Step 4 [S4]: Check for leftovers

Execute the script on the full edited text, or on the proposed replacements in review-only mode. Pass one `--category` for each of these IDs that the table contains, or `--category none`: `negative-parallelism`, `rule-of-three`, `copula-avoidance`, `fit-assertion`, `significance-inflation`, `ing-tail`, `corporate-softener`, `signposting`.

```bash
python3 "{SKILL_DIR}/scripts/residual_check.py" --category {id} --category {id} <<'EDITED_TEXT'
{text}
EDITED_TEXT
```

| Exit code | Action |
|---|---|
| `0` | Compare the text with the catalogs once more. A synonym that keeps the same structure is still a tell |
| `1` | Rewrite only the reported spans and run once more. Report what is still flagged as unresolved |
| `2` | Fix the invocation that the JSON names and run once more |
| Any other, or `2` again | Report that the script check did not run |

**VERIFY**: The script exited `0`, or the answer names what is unresolved or did not run.

### Step 5 [S5]: Deliver

Answer in this order: `Route: {ROUTE}`, the findings table, the full edited text (the replacements in review-only mode), and `Re-scan: script={pass|fail|not run}, remaining={N}`.

**VERIFY**: All four parts are there, and `remaining` counts every tell that is still in the text.

## Preservation rules

Over-correction damages natural text. MUST preserve:

- Facts, certainty, intensity, and register. Add no softeners.
- Intentional loanwords and code-switching such as `프로세스`, `톤`, and `내로남불`.
- Genuine rhetorical questions such as `내가 왜 이해해줘야 함?`.
- A consistent nonstandard spacing pattern or voice.
- In English, a single intentional em dash, real terms of art, and the strength of the author's own claims.
