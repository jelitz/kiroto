---
name: kiroto-spec-quick
description: Run all four kiroto spec phases (init, requirements, design, tasks) in one pass for a small feature. It asks for approval after each document, or records all of them as approved without asking when --auto is given. Use only when the user asks to do the spec phases in one pass, and pass --auto only when they chose to skip the approvals.
allowed-tools: Read(${CLAUDE_PLUGIN_ROOT}/**), Read(/${CLAUDE_PLUGIN_ROOT}/**)
argument-hint: <project-description> [--auto]
---

# Quick Spec Generator

<instructions>
## Automatic Mode

If `$ARGUMENTS` contains `--auto`, run in automatic mode:
- Run all 4 phases in a row without asking for approval between them
- Display progress after each phase (e.g., "Phase 1/4 complete: spec initialized")
- Phases 2-4 end with a "Next Phase" section that asks for approval, written for standalone use; skip it and continue to the next phase
- Stop after Phase 4, or when a phase fails

## Interactive Mode

Without `--auto`, the user approves each document before the next phase uses it. After Phases 2 and 3, summarize the document, ask whether they approve it, and act on the answer:
- **Approved**: Set that document's `approved` to `true` in spec.json and continue
- **Changes requested**: Revise the document, run its review gate again, and ask again
- **Neither**: Stop, keep `approved: false`, and show the current state

In Phase 4, `kiroto-spec-tasks` itself asks for approval of `tasks.md`. Approval comes only from the user's answer; never set `approved: true` on your own judgment.

---

## Core Task
Execute 4 spec phases sequentially. In automatic mode, execute all phases without stopping. In interactive mode, get the user's approval of each document before the next phase.

Phase 4 ends with the task-graph sanity review in `kiroto-spec-tasks`, which reads requirements, design, and the task plan together. Report its verdict instead of running another review over the same files.

## Execution Steps

### Step 1: Parse Arguments and Initialize

Parse `$ARGUMENTS`:
- If contains `--auto`: **Automatic Mode** (execute all 4 phases)
- Otherwise: **Interactive Mode** (ask for approval of each document)
- Extract description (remove `--auto` flag if present)

Example:
```
"User profile with avatar upload --auto" → mode=automatic, description="User profile with avatar upload"
"User profile feature" → mode=interactive, description="User profile feature"
```

Display mode banner and proceed to Step 2.

### Step 2: Execute Phase Loop

Execute these 4 phases in order:

---

#### Phase 1: Initialize Spec (Direct Implementation)

**Core Logic**:

1. **Check for Brief**:
   - If `docs/specs/{feature-name}/brief.md` exists (created by `/kiroto-discovery`), read it for discovery context (problem, approach, scope, constraints)
   - Use brief content as the project description instead of `$ARGUMENTS`

2. **Generate Feature Name**:
   - Convert description to kebab-case
   - Example: "User profile with avatar upload" → "user-profile-avatar-upload"
   - Keep name concise (2-4 words ideally)

3. **Check Uniqueness**:
   - Use Glob to check `docs/specs/*/`
   - If directory exists with only `brief.md` (no `spec.json`), use that directory (discovery created it)
   - Otherwise if feature name exists, append `-2`, `-3`, etc.

4. **Create Directory**:
   - Use Bash: `mkdir -p docs/specs/{feature-name}` (skip if already exists from discovery)

5. **Initialize Files from Templates**:

   a. Read templates:
   ```
   - ${CLAUDE_PLUGIN_ROOT}/templates/specs/init.json
   - ${CLAUDE_PLUGIN_ROOT}/templates/specs/requirements-init.md
   ```

   b. Replace placeholders:
   ```
   {{FEATURE_NAME}} → feature-name
   {{TIMESTAMP}} → current ISO 8601 timestamp (use `date -u +"%Y-%m-%dT%H:%M:%SZ"`)
   {{PROJECT_DESCRIPTION}} → description
   {{LANG_CODE}} → language code (detect from user's input language, default to `en`)
   ```

   c. Write files using Write tool:
   ```
   - docs/specs/{feature-name}/spec.json
   - docs/specs/{feature-name}/requirements.md
   ```

6. **Output Progress**: "Phase 1/4 complete: Spec initialized at docs/specs/{feature-name}/"

Continue to Phase 2 in both modes; nothing created here needs approval.

---

#### Phase 2: Generate Requirements

Invoke `/kiroto-spec-requirements {feature-name}` via the Skill tool.

Wait for completion. Skip its "Next Phase" section (it is for standalone usage).

**Output Progress**: "Phase 2/4 complete: Requirements generated"

**Automatic Mode**: Continue to Phase 3.

**Interactive Mode**: Ask for approval of `requirements.md` as described above, then continue to Phase 3.

---

#### Phase 3: Generate Design

Invoke `/kiroto-spec-design {feature-name}` via the Skill tool. In automatic mode, add `-y`, which records the requirements as approved.

Wait for completion. Skip its "Next Phase" section.

**Output Progress**: "Phase 3/4 complete: Design generated"

**Automatic Mode**: Continue to Phase 4.

**Interactive Mode**: Ask for approval of `design.md` as described above, then continue to Phase 4.

---

#### Phase 4: Generate Tasks

Invoke `/kiroto-spec-tasks {feature-name}` via the Skill tool. In automatic mode, add `-y`, which records requirements, design, and tasks as approved. Without it, the skill summarizes the task list and asks the user to approve it.

Wait for completion. Skip its "Next Phase" section.

**Output Progress**: "Phase 4/4 complete: Tasks generated"

**All 4 phases complete.**

Output final completion summary (see Output Description section) and exit.

---

## Important Constraints

### Error Handling
- Any phase failure stops the workflow
- Display error and current state
- Offer to recover from the failed phase

</instructions>

## Output Description

### Mode Banners

**Interactive Mode**:
```
Quick Spec Generation (Interactive Mode)

You will be asked to approve each document before the next phase.
Note: Skips gap analysis and design validation.
```

**Automatic Mode**:
```
Quick Spec Generation (Automatic Mode)

All phases execute automatically without prompts.
Note: Skips optional validations (gap analysis, design review) and user approval prompts. Internal review gates still run.
```

### Intermediate Output

After each phase, show brief progress. In interactive mode, say that you are continuing only after the approval:
```
Spec initialized at docs/specs/{feature}/
Requirements generated → Continuing to design...
Design generated → Continuing to tasks...
```

### Final Completion Summary

Provide output in the language specified in `spec.json`:

```
Quick Spec Generation Complete!

Generated Files:
- docs/specs/{feature}/spec.json
- docs/specs/{feature}/requirements.md ({X} requirements)
- docs/specs/{feature}/design.md ({Y} components, {Z} endpoints)
- docs/specs/{feature}/tasks.md ({N} tasks)

Skipped: /kiroto-validate-gap, /kiroto-validate-design

Task-graph sanity review: PASS (independent | inline)

Next Steps:
1. Review the generated specs (especially design.md). They were recorded as approved without asking you
2. Optional: ask for a gap analysis or a design review
3. Start implementation: `/kiroto-impl {feature}`
```

In interactive mode, leave out step 1; the user has already approved each document.

## Safety & Fallback

### Error Scenarios

**Template Missing**:
- Check `${CLAUDE_PLUGIN_ROOT}/templates/specs/` exists
- Report specific missing file
- Exit with error

**Directory Creation Failed**:
- Check permissions
- Report error with path
- Exit with error

**Phase Execution Failed** (Phase 2-4):
- Stop workflow
- Show current state and completed phases
- Offer to continue from `kiroto-spec-{next-phase} {feature}`, and invoke it when the user agrees

**Task-Graph Sanity Review Failed** (Phase 4 stops without writing `tasks.md`):
- Stop workflow
- Report the exact contradiction, missing prerequisite, or task-plan issue
- Offer a targeted follow-up with `kiroto-spec-design {feature}`, `kiroto-spec-tasks {feature}`, or direct edits depending on the finding, and run it when the user agrees

**User Cancellation** (Interactive Mode):
- Stop gracefully
- Show completed phases
- Say that the remaining phases can continue whenever the user asks
