---
name: kiroto-spec-init
description: Create a new kiroto spec in docs/specs/ (spec.json and an initial requirements.md) from a project description. Use when discovery has settled on a new spec or the user asks to start one. If the scope is still open, use kiroto-discovery first.
allowed-tools: Bash, Read, Write, Glob, Skill, AskUserQuestion
argument-hint: <project-description>
---

# Spec Initialization

<instructions>
## Core Task
Generate a unique feature name from the project description ($ARGUMENTS) and initialize the specification structure.

## Execution Steps
1. **Check for Brief**: If `docs/specs/{feature-name}/brief.md` exists (created by `/kiroto-discovery`), read it. The brief contains problem, approach, scope, and constraints from the discovery session. Use this to pre-fill the project description and skip clarification questions that the brief already answers.
2. **Clarify Intent**: The Project Description in requirements.md must contain three elements: (a) who has the problem, (b) current situation, (c) what should change. If a brief.md exists and covers these, skip to step 3. Otherwise, ask the user to clarify before proceeding. Ask as many questions as needed; do not fill in gaps with your own assumptions.
3. **Check Uniqueness**: Verify `docs/specs/` for naming conflicts. If the directory already exists with only `brief.md` (no `spec.json`), use that directory (discovery created it).
4. **Create Directory**: `docs/specs/[feature-name]/` (skip if already exists from discovery)
5. **Initialize Files Using Templates**:
   - Read `${CLAUDE_PLUGIN_ROOT}/templates/specs/init.json`
   - Read `${CLAUDE_PLUGIN_ROOT}/templates/specs/requirements-init.md`
   - Replace placeholders:
     - `{{FEATURE_NAME}}` → generated feature name
     - `{{TIMESTAMP}}` → current ISO 8601 timestamp
     - `{{PROJECT_DESCRIPTION}}` → from brief.md if available, otherwise $ARGUMENTS
     - `{{LANG_CODE}}` → language code (detect from user's input language, default to `en`)
   - Write `spec.json` and `requirements.md` to spec directory

## Important Constraints
- Do NOT generate requirements, design, or tasks in this skill. It only creates spec.json and the initial requirements.md; the next phase writes the requirements.
</instructions>

## Output Description
Provide output in the language specified in `spec.json` with the following structure:

1. **Generated Feature Name**: `feature-name` format with 1-2 sentence rationale
2. **Project Summary**: Brief summary (1 sentence)
3. **Created Files**: Bullet list with full paths
4. **Next Step**: One line saying that requirements come next (see Next Phase)

**Format Requirements**:
- Use Markdown headings (##, ###)
- Wrap commands in code blocks
- Keep total output concise
- Use clear, professional language per `spec.json.language`

## Next Phase: Requirements

Nothing created here needs approval, so continue in the same turn: invoke `kiroto-spec-requirements {feature-name}` through the Skill tool instead of asking the user to type a command. Stop after the summary only when the user asked just to create the spec.

When `kiroto-spec-batch` drives the phases, skip this section; the batch sets the order.

## Safety & Fallback
- **Ambiguous Feature Name**: If feature name generation is unclear, propose 2-3 options and ask user to select
- **Template Missing**: If template files don't exist in `${CLAUDE_PLUGIN_ROOT}/templates/specs/`, report error with specific missing file path and suggest checking repository setup
- **Directory Conflict**: If feature name already exists, append numeric suffix (e.g., `feature-name-2`) and notify user of automatic conflict resolution
- **Write Failure**: Report error with specific path and suggest checking permissions or disk space
