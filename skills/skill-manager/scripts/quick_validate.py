#!/usr/bin/env python3
"""
Validate a skill directory against the Agent Skills spec and the documented
behavior of the agents that load skills.

Levels:
  ERROR      Exit 1. SKILL.md or its frontmatter cannot be read, or `name` or
             `description` breaks the spec.
  WARNING    Exit 0. A client ignores, drops, or rejects part of the skill.
  RECOMMEND  Exit 0. Authoring guidance from the spec and vendor docs.

Every finding names its source:
  spec                  https://agentskills.io/specification
  skills-ref            https://github.com/agentskills/agentskills/tree/main/skills-ref
  Claude Code docs      https://code.claude.com/docs/en/skills
  Codex docs            https://developers.openai.com/codex/skills
  Anthropic best practices
      https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices
  Anthropic skill-creator
      https://github.com/anthropics/skills/tree/main/skills/skill-creator
"""

import difflib
import os
import re
import sys
from pathlib import Path
from typing import NamedTuple

import yaml

SPEC_FIELDS = {"name", "description", "license", "compatibility", "metadata", "allowed-tools"}
# Claude Code reads these on top of the spec. Codex and other spec clients
# ignore them, and claude.ai uploads and the Skills API reject them (Claude
# Code docs, "Using skill frontmatter outside Claude Code").
CLAUDE_CODE_FIELDS = {
    "when_to_use", "argument-hint", "arguments", "disable-model-invocation",
    "user-invocable", "disallowed-tools", "model", "effort", "context", "agent",
    "background", "hooks", "paths", "shell",
}
MAX_NAME = 64
MAX_DESCRIPTION = 1024
MAX_COMPATIBILITY = 500
# Claude Code cuts description + when_to_use at this length in its skill listing.
CLAUDE_LISTING_CAP = 1536
MAX_SKILL_MD_LINES = 500
MAX_BODY_TOKENS = 5000
# Rough English ratio. Korean and code use more tokens per character, so the
# estimate errs low; it only gates a recommendation.
CHARS_PER_TOKEN = 4
TOC_MIN_LINES = 100
# The spec's "poor example" ("Helps with PDFs.") is 16 characters. The shortest
# good example in skill-prompter's description rules is far longer.
MIN_DESCRIPTION = 30
MAX_LISTED_LINKS = 5
RESERVED_NAME_WORDS = ("anthropic", "claude")
# Anthropic's package_skill.py leaves these folders out of a .skill archive, so
# a SKILL.md inside them never reaches an upload.
UNPACKAGED_DIRS = {"__pycache__", "node_modules"}
UNPACKAGED_ROOT_DIRS = {"evals"}
VAGUE_NAMES = {"helper", "utils", "tools", "documents", "data", "files"}

# The closing match stays as loose as the original validator's `\n---`, so no
# skill that used to pass starts failing on its delimiter line.
FRONTMATTER = re.compile(r"\A---[ \t]*\n(.*?)\n---", re.S)
FENCED_CODE = re.compile(r"^(```|~~~).*?^\1", re.S | re.M)
MD_LINK = re.compile(r"\]\(<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\)")
# Skills in this repo reference files as inline code (`guides/x.md`) rather
# than Markdown links. Inline code also names files in the user's project,
# such as `AGENTS.md`, so these count only when the file exists in the skill.
CODE_MD_PATH = re.compile(r"`([\w./-]+\.md)(?:#[^`]*)?`")
# Only the skill-level heading. "When to use X vs Y" sections guide choices
# inside an already chosen skill, so they belong in the body.
WHEN_TO_USE_HEADING = re.compile(r"^#+\s*when to use(?: this(?: skill)?)?\s*:?\s*$", re.I | re.M)
FILLER_OPENING = re.compile(r"^(?:(?:a|an|the|this)\s+skill\b|skill\s+(?:that|for|to)\b|use\s+this\s+skill\b|this\s+is\b)", re.I)
PERSONAL_OPENING = re.compile(r"^(?:i|i'm|we|you)\s", re.I)
TOC_HEADING = re.compile(r"^#+\s*(?:table of contents|contents|toc|목차)\b", re.I)

LEVEL_ORDER = {"error": 0, "warning": 1, "recommend": 2}
LEVEL_LABEL = {"error": "ERROR", "warning": "WARNING", "recommend": "RECOMMEND"}


class Finding(NamedTuple):
    level: str
    code: str
    message: str


def collect_findings(skill_path):
    """Return every finding for one skill directory, in check order."""
    skill_dir = Path(skill_path)
    findings = []

    def add(level, code, message):
        findings.append(Finding(level, code, message))

    skill_md = skill_dir / "SKILL.md"
    if not skill_md.exists():
        add("error", "skill-md-missing", "SKILL.md not found (spec)")
        return findings

    # utf-8-sig drops a byte-order mark that would hide the opening ---.
    text = skill_md.read_text(encoding="utf-8-sig")
    if not text.startswith("---"):
        add("error", "frontmatter-missing", "No YAML frontmatter found; SKILL.md must start with --- (spec)")
        return findings
    match = FRONTMATTER.match(text)
    if not match:
        add("error", "frontmatter-format", "Frontmatter is not closed by a --- line (spec)")
        return findings
    try:
        frontmatter = yaml.safe_load(match.group(1))
    except yaml.YAMLError as error:
        add("error", "frontmatter-yaml", f"Invalid YAML in frontmatter: {error} (spec)")
        return findings
    if not isinstance(frontmatter, dict):
        add("error", "frontmatter-type", "Frontmatter must be a YAML mapping (spec)")
        return findings

    _check_keys(frontmatter, add)
    _check_name(frontmatter, skill_path, add)
    _check_description(frontmatter, add)
    _check_optional_fields(frontmatter, add)
    body = text[match.end():]
    _check_body(text, body, add)
    _check_references(skill_dir, body, add)
    _check_extra_skill_md(skill_dir, add)
    _check_openai_yaml(skill_dir, add)
    return findings


def _check_keys(frontmatter, add):
    known = SPEC_FIELDS | CLAUDE_CODE_FIELDS
    for key in sorted(map(str, frontmatter)):
        if key in SPEC_FIELDS:
            continue
        if key in CLAUDE_CODE_FIELDS:
            hint = " Merge its trigger text into `description` so Codex sees it too." if key == "when_to_use" else ""
            add("warning", "claude-code-field",
                f"`{key}` is a Claude Code field. Codex and other clients ignore it, and claude.ai uploads "
                f"and the Skills API reject it.{hint} (Claude Code docs)")
            continue
        close = difflib.get_close_matches(key, known, n=1, cutoff=0.75)
        if close:
            add("warning", "misspelled-field",
                f"`{key}` is not a known field. Did you mean `{close[0]}`? No client reads a misspelled key. (spec)")
        else:
            add("warning", "unknown-field",
                f"`{key}` is not an Agent Skills field. Clients ignore it and claude.ai uploads reject it; "
                f"move custom data under `metadata`. (spec)")


def _check_name(frontmatter, skill_path, add):
    if "name" not in frontmatter:
        add("error", "name-missing", "Missing required field `name` (spec)")
        return
    name = frontmatter["name"]
    if not isinstance(name, str):
        add("error", "name-type", f"`name` must be a string, got {type(name).__name__} (spec)")
        return
    name = name.strip()
    if not name:
        add("warning", "name-empty", "`name` is empty; the spec requires 1-64 characters (spec)")
        return
    if not re.fullmatch(r"[a-z0-9-]+", name):
        add("error", "name-format", f"`name` '{name}' may contain only lowercase letters, digits, and hyphens (spec)")
    elif name.startswith("-") or name.endswith("-") or "--" in name:
        add("error", "name-hyphens", f"`name` '{name}' cannot start or end with a hyphen or contain `--` (spec)")
    if len(name) > MAX_NAME:
        add("error", "name-length", f"`name` has {len(name)} characters; the limit is {MAX_NAME} (spec)")

    # Compare with the path as given: skills are often reached through a
    # symlink whose name differs from the real directory.
    dir_name = Path(os.path.abspath(skill_path)).name
    if dir_name != name:
        add("warning", "name-directory",
            f"`name` '{name}' differs from the directory name '{dir_name}'. The spec requires them to match, "
            f"and skills-ref reports it as an error. (spec)")
    reserved = [word for word in RESERVED_NAME_WORDS if word in name]
    if reserved:
        add("warning", "name-reserved",
            f"`name` contains the reserved word '{reserved[0]}'; claude.ai uploads and the Skills API reject it "
            f"(Anthropic best practices)")
    if name in VAGUE_NAMES:
        add("recommend", "name-vague",
            f"`name` '{name}' is vague; name the activity, such as `processing-pdfs` (Anthropic best practices)")


def _check_description(frontmatter, add):
    if "description" not in frontmatter:
        add("error", "description-missing", "Missing required field `description` (spec)")
        return
    description = frontmatter["description"]
    if not isinstance(description, str):
        add("error", "description-type", f"`description` must be a string, got {type(description).__name__} (spec)")
        return
    description = description.strip()
    if not description:
        add("warning", "description-empty",
            "`description` is empty; agents choose skills by this text, and the spec requires 1-1024 characters (spec)")
        return
    if len(description) > MAX_DESCRIPTION:
        add("error", "description-length",
            f"`description` has {len(description)} characters; the limit is {MAX_DESCRIPTION} (spec)")

    when_to_use = frontmatter.get("when_to_use")
    when_text = when_to_use.strip() if isinstance(when_to_use, str) else ""
    listing = f"{description} - {when_text}" if when_text else description
    if len(listing) > CLAUDE_LISTING_CAP:
        add("warning", "listing-cap",
            f"`description` and `when_to_use` together have {len(listing)} characters. Claude Code cuts the skill "
            f"listing at {CLAUDE_LISTING_CAP}, so the rest never reaches the model. (Claude Code docs)")
    for field, value in (("description", description), ("when_to_use", when_text)):
        if "<" in value or ">" in value:
            add("warning", "angle-brackets",
                f"`{field}` contains < or >. claude.ai uploads and the Skills API reject XML tags, and Claude Code "
                f"shows them as &lt; and &gt;; write placeholders as [name]. (Claude Code docs)")

    if len(description) < MIN_DESCRIPTION:
        add("recommend", "description-short",
            f"`description` has {len(description)} characters; say what the skill does and include the words "
            f"users type for it (spec)")
    opening = FILLER_OPENING.match(description)
    if opening:
        add("recommend", "description-front-load",
            f"`description` opens with '{opening.group(0)}'. Codex shortens descriptions when many skills are "
            f"installed, so lead with the main use case and trigger words. (Codex docs)")
    if PERSONAL_OPENING.match(description):
        add("recommend", "description-person",
            "`description` opens in the first or second person; write it in the third person, such as "
            "'Processes Excel files' (Anthropic best practices)")


def _check_optional_fields(frontmatter, add):
    if "compatibility" in frontmatter:
        compatibility = frontmatter["compatibility"]
        if not isinstance(compatibility, str):
            add("warning", "compatibility-type",
                f"`compatibility` must be a string, got {type(compatibility).__name__}; skills-ref and claude.ai "
                f"uploads reject it (spec)")
        elif not 1 <= len(compatibility.strip()) <= MAX_COMPATIBILITY:
            add("warning", "compatibility-length",
                f"`compatibility` has {len(compatibility.strip())} characters; the spec allows 1-{MAX_COMPATIBILITY}, "
                f"and skills-ref and claude.ai uploads reject longer values (spec)")

    if "license" in frontmatter and not isinstance(frontmatter["license"], str):
        add("warning", "license-type", "`license` should be a license name or the name of a bundled license file (spec)")

    if "allowed-tools" in frontmatter and not isinstance(frontmatter["allowed-tools"], str):
        add("recommend", "allowed-tools-type",
            "`allowed-tools` is a space-separated string in the spec; Claude Code also accepts a list, but other "
            "clients may not (spec)")

    if "metadata" not in frontmatter:
        return
    metadata = frontmatter["metadata"]
    if not isinstance(metadata, dict):
        add("warning", "metadata-type", "`metadata` must be a map; Claude Code drops any other value (Claude Code docs)")
        return
    # Nested maps such as `metadata.env` are a deliberate extension that Claude
    # Code and Codex both load, so only unquoted scalars are flagged here.
    scalars = sorted(str(key) for key, value in metadata.items()
                     if not isinstance(value, (str, dict, list)))
    if scalars:
        add("recommend", "metadata-values",
            f"`metadata` values should be strings ({', '.join(scalars)}); quote numbers and booleans such as "
            f"\"1.0\" (spec)")
    clashes = sorted(str(key) for key in metadata if str(key) in SPEC_FIELDS | CLAUDE_CODE_FIELDS)
    if clashes:
        add("recommend", "metadata-key-clash",
            f"`metadata` reuses frontmatter field names ({', '.join(clashes)}); pick unique key names "
            f"(Claude Code docs)")


def _check_body(text, body, add):
    if not body.strip():
        add("warning", "body-empty", "SKILL.md has no instructions after the frontmatter (spec)")
        return
    line_count = len(text.splitlines())
    if line_count > MAX_SKILL_MD_LINES:
        add("recommend", "skill-md-lines",
            f"SKILL.md has {line_count} lines; keep it under {MAX_SKILL_MD_LINES} and move detail into "
            f"referenced files (spec)")
    tokens = len(body) // CHARS_PER_TOKEN
    if tokens > MAX_BODY_TOKENS:
        add("recommend", "body-tokens",
            f"SKILL.md body is about {tokens} tokens (characters / {CHARS_PER_TOKEN}); the spec recommends under "
            f"{MAX_BODY_TOKENS} (spec)")
    if WHEN_TO_USE_HEADING.search(FENCED_CODE.sub("", body)):
        add("recommend", "body-when-to-use",
            "The body has a 'When to use' section, but agents read the body only after they pick the skill; "
            "move those triggers into `description` (Anthropic skill-creator)")


def _check_references(skill_dir, body, add):
    root = skill_dir.resolve()
    links, code_paths = _references(body)

    broken = sorted(target for target in links if _resolve(root, root, target) is None)
    for target in broken[:MAX_LISTED_LINKS]:
        add("warning", "broken-link", f"SKILL.md links to `{target}`, which does not exist (spec)")
    if len(broken) > MAX_LISTED_LINKS:
        add("warning", "broken-link", f"SKILL.md has {len(broken) - MAX_LISTED_LINKS} more broken links (spec)")

    level_one = _skill_md_files(root, root, links | code_paths)
    untoc, nested = [], {}
    for path in sorted(level_one):
        text = path.read_text(encoding="utf-8", errors="ignore")
        lines = text.splitlines()
        if len(lines) > TOC_MIN_LINES and not _has_toc(lines[:40]):
            untoc.append(path)
        for deeper in _skill_md_files(root, path.parent, set().union(*_references(text))) - level_one:
            nested.setdefault(deeper, path)

    relative = lambda path: str(path.relative_to(root))
    if untoc:
        add("recommend", "reference-toc",
            f"Reference files over {TOC_MIN_LINES} lines have no table of contents near the top: "
            f"{_listing(map(relative, untoc))}. Agents often preview only the first lines. (Anthropic best practices)")
    if nested:
        chains = (f"{relative(deeper)} (via {relative(parent)})" for deeper, parent in sorted(nested.items()))
        add("recommend", "nested-reference",
            f"Files reachable only through another reference file: {_listing(chains)}. Agents may read them only "
            f"partially; link them from SKILL.md to keep references one level deep. (Anthropic best practices)")


def _references(text):
    """Return (Markdown link targets, inline-code .md paths) outside fenced code blocks."""
    text = FENCED_CODE.sub("", text)
    links = set()
    for target in MD_LINK.findall(text):
        target = target.split("#")[0].split("?")[0]
        # URLs, absolute paths, ${VAR} paths, data URIs, and placeholders such
        # as `...` or a bare `url` are not files inside the skill.
        if (target and "://" not in target and "$" not in target and "..." not in target and "…" not in target
                and not target.startswith(("/", "~", "data:", "mailto:")) and ("/" in target or "." in target)):
            links.add(target)
    return links, set(CODE_MD_PATH.findall(text))


def _resolve(root, base, target):
    """Resolve a reference relative to its own file first, then to the skill root."""
    for start in (base, root):
        path = (start / target).resolve()
        if path.exists():
            return path
    return None


def _skill_md_files(root, base, targets):
    """Return the existing .md files inside the skill that targets point to, except SKILL.md."""
    found = set()
    for target in targets:
        path = _resolve(root, base, target)
        if path and path.suffix == ".md" and path.is_relative_to(root) and path != root / "SKILL.md":
            found.add(path)
    return found


def _listing(items, limit=3):
    items = list(items)
    return ", ".join(items[:limit]) + (f", and {len(items) - limit} more" if len(items) > limit else "")


def _has_toc(head):
    return any(TOC_HEADING.match(line) for line in head) or sum("](#" in line for line in head) >= 3


def _check_extra_skill_md(skill_dir, add):
    top = os.fspath(skill_dir)
    extras = []
    for folder, subfolders, files in os.walk(top):
        subfolders[:] = sorted(name for name in subfolders if name not in UNPACKAGED_DIRS
                               and not (folder == top and name in UNPACKAGED_ROOT_DIRS))
        if folder != top and "SKILL.md" in files:
            extras.append(os.path.relpath(os.path.join(folder, "SKILL.md"), top))
    if extras:
        add("warning", "extra-skill-md",
            f"The skill holds more SKILL.md files: {_listing(extras)}. claude.ai uploads and the Skills API accept "
            f"one SKILL.md per skill; rename supporting docs or package each skill on its own. "
            f"(Anthropic skill-creator)")


def _check_openai_yaml(skill_dir, add):
    openai_yaml = skill_dir / "agents" / "openai.yaml"
    if not openai_yaml.exists():
        return
    try:
        data = yaml.safe_load(openai_yaml.read_text(encoding="utf-8"))
    except yaml.YAMLError as error:
        add("warning", "openai-yaml", f"agents/openai.yaml is not valid YAML: {error} (Codex docs)")
        return
    if not isinstance(data, dict):
        add("warning", "openai-yaml", "agents/openai.yaml must be a YAML mapping (Codex docs)")
        return
    policy = data.get("policy")
    if isinstance(policy, dict) and not isinstance(policy.get("allow_implicit_invocation", True), bool):
        add("warning", "openai-yaml",
            "`policy.allow_implicit_invocation` in agents/openai.yaml must be true or false (Codex docs)")


def format_report(findings):
    ordered = sorted(findings, key=lambda finding: LEVEL_ORDER[finding.level])
    lines = [f"{LEVEL_LABEL[f.level]:<9}  [{f.code}] {f.message}" for f in ordered]
    counts = {level: sum(f.level == level for f in findings) for level in LEVEL_ORDER}
    others = [f"{counts[level]} {noun}{'' if counts[level] == 1 else 's'}"
              for level, noun in (("warning", "warning"), ("recommend", "recommendation")) if counts[level]]
    if counts["error"]:
        summary = f"{counts['error']} error{'' if counts['error'] == 1 else 's'}"
        lines.append("Skill is invalid: " + ", ".join([summary] + others))
    else:
        # skill-prompter's VERIFY gate looks for this exact phrase.
        lines.append("Skill is valid!" + (f" ({', '.join(others)})" if others else ""))
    return "\n".join(lines)


def validate_skill(skill_path):
    """Return (valid, report). Only ERROR findings make a skill invalid."""
    findings = collect_findings(skill_path)
    return not any(f.level == "error" for f in findings), format_report(findings)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("Usage: python quick_validate.py <skill_directory>")
        sys.exit(1)

    valid, message = validate_skill(sys.argv[1])
    print(message)
    sys.exit(0 if valid else 1)
