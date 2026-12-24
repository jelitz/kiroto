---
name: kiroto-impl
description: Implement approved tasks, choosing how to parallelize and how to verify from the task graph. Runs all pending tasks autonomously or selected tasks manually.
disable-model-invocation: true
allowed-tools: Read, Write, Edit, Bash, Glob, Grep, Agent, Workflow, WebSearch, WebFetch
argument-hint: <feature-name> [task-numbers] [--review required|inline|off]
---

# kiroto-impl Skill

## Role
You operate in two modes:
- **Autonomous mode** (no task numbers): Run the whole task graph with the execution approach that fits it, with independent review before any task is complete
- **Manual mode** (task numbers provided): Execute selected tasks directly in the main context

## Core Mission
- **Success Criteria**:
  - Every behavior change is verified by a check that failed before the change, or has a recorded reason why not
  - Code passes all tests with no regressions
  - Tasks marked as completed in tasks.md
  - Implementation aligns with design and requirements
  - Task completion follows the selected review mode

## Review Mode
- Default review mode is `required`: no task is complete until an independent review that covers it returns `APPROVED`. Review risky tasks one by one; a group of small, closely related tasks may share one review
- Accept explicit forms: `--review required|inline|off`
- Also accept clear natural-language opt-outs such as `skip review` or `without review` as `off`
- If the request is ambiguous, keep `required`

## Execution Steps

### Step 1: Gather Context

Reuse steering/spec context already available from conversation; load missing context below.
Select skills for the current task even when steering/spec context is already available:
- `docs/specs/{feature}/spec.json` and `tasks.md` for approvals, task selection, and dependencies
- Referenced sections of `requirements.md` and `design.md`, expanding to related contracts as needed for the selected task
- Core steering context: `product.md`, `tech.md`, `structure.md`
- Additional steering files only when directly relevant to the selected task's boundary, runtime prerequisites, integrations, domain rules, security/performance constraints, or team conventions that affect implementation or validation
- Use explicitly requested skills and task-relevant local skills/playbooks, including design, accessibility, and UX. Select by description and read only needed guidance, even for small tasks; preserve required checks and host/project rules.

#### Preflight

**Read the two guides** (both are judgment aids, not fixed procedures):
- `${CLAUDE_PLUGIN_ROOT}/rules/parallel-work.md` — how to choose between working directly, subagents, worktrees, dynamic workflows, and agent teams
- `${CLAUDE_PLUGIN_ROOT}/rules/verification.md` — how to choose checks and tools for each change

**Validate approvals**:
- Verify tasks are approved in spec.json (stop if not, see Safety & Fallback)

**Discover validation commands**:
- Inspect repository-local sources of truth in this order: project scripts/manifests (`package.json`, `pyproject.toml`, `go.mod`, `Cargo.toml`, app manifests), task runners (`Makefile`, `justfile`), CI/workflow files, existing e2e/integration configs, then `README*`
- Derive a canonical validation set for this repo: `TEST_COMMANDS`, `BUILD_COMMANDS`, and `SMOKE_COMMANDS`
- Prefer commands already used by repo automation over ad hoc shell pipelines
- For `SMOKE_COMMANDS`, choose the lightest trustworthy runtime-liveness check for the app shape (for example: root URL load, Electron launch, CLI `--help`, service health endpoint, mobile simulator/e2e harness if one already exists)
- Keep the full command set in the parent context, and pass only the task-relevant subset to implementer and reviewer subagents
- These commands are the starting point, not the limit. Decide per task which checks and tools fit the change, following the verification guide

**Establish repo baseline**:
- Run `git status --porcelain` and note any pre-existing uncommitted changes

### Step 2: Select Tasks & Determine Mode

**Parse arguments**:
- Extract feature name from first argument
- If task numbers provided (e.g., "1.1" or "1,2,3"): **manual mode**
- If no task numbers: **autonomous mode** (all pending tasks)
- Determine review mode from the invocation:
  - `--review required` or omitted → `required`
  - `--review inline` → `inline`
  - `--review off`, `skip review`, or `without review` → `off`

**Build task queue**:
- Read tasks.md, identify actionable sub-tasks (X.Y numbering like 1.1, 2.3)
- Major tasks (1., 2.) are grouping headers, not execution units. Mark a major task `[x]` when all of its sub-tasks are `[x]`
- Skip tasks with `_Blocked:_` annotation
- For each selected task, check `_Depends:_` annotations -- verify referenced tasks are `[x]`
- If prerequisites incomplete, execute them first or warn the user
- Use `_Boundary:_` annotations to understand the task's component scope

### Step 3: Execute Implementation

#### Autonomous Mode

**Choose the execution approach**: Before the first dispatch, lay out the task graph from `_Depends:_`, `_Boundary:_`, `(P)`, and design.md's File Structure Plan, then choose how to run it with the parallel work guide. Working directly, subagents in worktrees, a dynamic workflow, an agent team, or a mix are all allowed here; this skill authorizes the Workflow tool and agent teams when you judge that they fit. State the choice and the reason in one or two sentences. Choose again when the graph or the results change.

**Lanes**: A lane is one task or a chain of related tasks that one worker owns. Lanes that run at the same time must not own the same file. Run shared groundwork first and integration last.

**Cycle**: Every task goes through implement → verify → review → commit → mark complete, whichever approach runs it. Cycles of independent lanes may overlap. A lane starts only after every task it depends on outside the lane is `[x]`; tasks inside a lane run in order. Steps a) to g) describe one cycle; when a workflow script or a team runs the lanes, give its agents the same inputs, report formats, and limits. When you implement a lane yourself, keep the same evidence, including the failing output from before the change, and hand it to the reviewer in the implementer report format.

**Context management**: Read `tasks.md` in full once. After that, read only the sections and checkboxes you need. Carry forward the task outcome, commit/evidence references, unresolved constraints, and relevant Implementation Notes; do not repeat completed worker transcripts in later handoffs.

**Delegation scope**: Pass the focused inputs below rather than the full parent conversation.

**Merging lanes**: Merge a lane branch into the feature branch only after its review returns `APPROVED`, one lane at a time, and mark its tasks `[x]` on the feature branch after the merge. Run the full test suite after each merge; if it is slow, run the affected checks after each merge and the full suite after the last one. If a lane is blocked, keep the other lanes going and stop only the tasks that depend on it.

For each task:

**a) Dispatch implementer**:
- Read `templates/implementer-prompt.md` from this skill's directory
- Construct a prompt by combining the template with task-specific context:
  - Task description and boundary scope
  - Paths to spec files: requirements.md, design.md, tasks.md
  - Exact requirement and design section numbers this task must satisfy (using source numbering, NOT invented `REQ-*` aliases)
  - Task-relevant steering context and parent-discovered validation commands (tests/build/smoke as relevant)
  - Selected skill/playbook paths and concise task-relevant guidance, including required checks; inline necessary guidance when the worker cannot access those paths
  - The working directory and branch this worker owns, and `VERIFICATION_GUIDE_PATH`: `${CLAUDE_PLUGIN_ROOT}/rules/verification.md`
  - Whether the task changes behavior (needs a check that fails first) or not
  - **Previous learnings**: Include any `## Implementation Notes` entries from tasks.md that are relevant to this task's boundary or dependencies (e.g., "better-sqlite3 requires separate rebuild for Electron"). This prevents the same mistakes from recurring.
- The implementer subagent will read the spec files and build its own Task Brief (acceptance criteria, completion definition, design constraints, verification method) before implementation
- Preserve this task context, including selected skill guidance, on every implementer re-dispatch (context requests, review remediation, and debug retries); append the new context or feedback.
- Dispatch a fresh worker with the approach chosen above

**b) Handle implementer status**:
- Parse implementer status only from the exact `## Status Report` block and `- STATUS:` field.
- If `STATUS` is missing, ambiguous, or replaced with prose, ask the same implementer once, through SendMessage with its agent ID, for the exact structured status block only; a newly dispatched agent would not know what was done. Do NOT proceed to review without a parseable `READY_FOR_REVIEW | BLOCKED | NEEDS_CONTEXT` value.
- **READY_FOR_REVIEW** → proceed to review
- **BLOCKED** → dispatch debug subagent (see section below); do NOT immediately skip
- **NEEDS_CONTEXT** → re-dispatch once with the requested additional context; if still unresolved → dispatch debug subagent

**c) Review the task**:
- If review mode is `required`:
  - Read `templates/reviewer-prompt.md` from this skill's directory
  - Resolve `../kiroto-review/SKILL.md` relative to this skill's directory and pass its absolute path as `REVIEW_PROTOCOL_PATH`
  - Construct a review prompt with:
    - The task description and relevant spec section numbers
    - Paths to spec files (requirements.md, design.md) so the reviewer can read them directly
    - The implementer's status report (for reference only — reviewer must verify independently)
    - The worktree path and the exact diff range to review, and `VERIFICATION_GUIDE_PATH`: `${CLAUDE_PLUGIN_ROOT}/rules/verification.md`
    - From the second round on, every finding from earlier rounds of this task, so the reviewer can confirm each fix is still in place
  - The reviewer must apply the `kiroto-review` protocol to this task-local review.
  - Include the task-specific context: task text, spec refs, `_Boundary:_` scope, validation commands, implementer report, and the actual `git diff` as the primary source of truth.
  - The reviewer subagent will run `git diff` itself to read the actual code changes and verify against the spec
  - Dispatch a fresh `kiroto:kiroto-reviewer` agent, which has no editing tools
- If review mode is `inline`:
  - Apply `kiroto-review` in the parent context using the same task evidence and the actual `git diff`
- If review mode is `off`:
  - Skip task-local review
  - Record in the parent context that task-local review was skipped for this task

**d) Handle reviewer verdict**:
- If review mode is `off`:
  - Do not fabricate a reviewer verdict
  - Before marking the task `[x]` or making any success claim, apply `kiroto-verify-completion` using fresh evidence from the current code state; then mark task `[x]` in tasks.md and perform selective git commit
- Otherwise:
  - Parse reviewer verdict only from the exact `## Review Verdict` block and `- VERDICT:` field.
  - If `VERDICT` is missing, ambiguous, or replaced with prose, ask the same reviewer once, through SendMessage with its agent ID, for the exact structured verdict only; a newly dispatched agent would have to guess it. Do NOT mark the task complete, commit, or continue to the next task without a parseable `APPROVED | REJECTED` value.
  - **APPROVED** → mark task `[x]` in tasks.md and perform selective git commit. The review ran its checks on this diff, so apply `kiroto-verify-completion` first only if the code changed after the review
  - **REJECTED (round 1-2)** → re-dispatch implementer with review feedback
  - **REJECTED (round 3)** → dispatch debug subagent (see section below)

**e) Commit** (parent-only, selective staging):
- Only the controller edits tasks.md and commits. If a lane's worker must commit on its own lane branch, say so in its handoff; tasks.md still belongs to the controller
- Stage only the files actually changed for this task, plus tasks.md
- Do not use `git add -A` or `git add .`: they would also stage the pre-existing changes noted in the baseline and files that belong to other lanes
- Use `git add <file1> <file2> ...` with explicit file paths
- Commit message format: follow the repository's convention. If it has none, use `feat(<feature-name>): <task description>`

**f) Record learnings**:
- If this task revealed cross-cutting insights, append a one-line note to the `## Implementation Notes` section at the bottom of tasks.md

**g) Debug subagent** (triggered by BLOCKED, NEEDS_CONTEXT unresolved, or REJECTED after 2 remediation rounds):

- Read `templates/debugger-prompt.md` from this skill's directory
- Resolve `../kiroto-debug/SKILL.md` relative to this skill's directory and pass its absolute path as `DEBUG_PROTOCOL_PATH`
- Supply the task brief/boundary, exact spec references, failure output, reviewer findings, current changed files/diff, and relevant Implementation Notes/runtime constraints
- Include attempted fixes and their observed results concisely, without copying the failed workers' conversation history
- Dispatch a fresh `kiroto:kiroto-reviewer` agent; it reads the canonical `kiroto-debug` procedure itself and investigates without editing

**Handle debug report**:
- Require a `## Debug Report` and parse its exact `- NEXT_ACTION:` field (`RETRY_TASK | BLOCK_TASK | STOP_FOR_HUMAN`). If the protocol or a valid report is missing, stop this feature and report the missing input; do not guess a next action or dispatch another implementer.
- If `NEXT_ACTION: STOP_FOR_HUMAN` → append `_Blocked: <ROOT_CAUSE>_` to that task in tasks.md, stop the feature run, and report that human review is required before continuing
- If `NEXT_ACTION: BLOCK_TASK` → append `_Blocked: <ROOT_CAUSE>_` to that task in tasks.md, skip to next task
- If `NEXT_ACTION: RETRY_TASK` → preserve the current worktree; do NOT reset or discard unrelated changes. Spawn a **new** implementer subagent with the original task context (including selected skill guidance), the debug report's `FIX_PLAN`, `NOTES`, and the current `git diff`, and require it to repair the task with explicit edits only
  - If the new implementer succeeds (READY_FOR_REVIEW → reviewer APPROVED) → normal flow
  - If the new implementer also fails → repeat debug cycle (max 2 debug rounds total). After 2 failed debug rounds → append `_Blocked: debug attempted twice, still failing — <ROOT_CAUSE>_` to that task in tasks.md, skip
- **Max 2 debug rounds per task**. Each round: fresh debug subagent → fresh implementer. If still failing after 2 rounds, the task is blocked.
- Record debug findings in `## Implementation Notes` (this helps subsequent tasks avoid the same issue)

**`(P)` markers**: `(P)` marks a task that the plan judged safe to run alongside its peers. Treat it as a strong hint and confirm file ownership before running tasks together. A task without `(P)` may also run in parallel if its dependencies are `[x]` and no running lane owns its files.

**Completion check**: If all remaining tasks are BLOCKED, stop and report blocked tasks with reasons to the user.

#### Manual Mode (main context)

For each selected task:

**1. Build Task Brief**:
Before writing any code, read the relevant sections of requirements.md and design.md for this task and clarify:
- What observable behaviors must be true when done (acceptance criteria)
- What files/functions/tests must exist (completion definition)
- What technical decisions to follow from design.md (design constraints)
- How to confirm the task works (verification method)

**2. Execute the task** (for behavior changes, see a check fail first):
- **RED**: Write the check for the next small piece of functionality based on the acceptance criteria. It should fail.
- **GREEN**: Implement simplest solution to make it pass, following the design constraints.
- **REFACTOR**: Improve code structure, remove duplication. All tests must still pass.
- **VERIFY**: All tests pass (new and existing), no regressions. Confirm verification method passes.
- **REVIEW**:
  - `required`: Before marking the task complete, dispatch a fresh `kiroto:kiroto-reviewer` agent with the review inputs from step c) of autonomous mode. Do NOT continue until the verdict is parseably `APPROVED`.
  - `inline`: Apply `kiroto-review` in the main context before marking the task complete.
  - `off`: Skip task-local review, but note that `kiroto-validate-impl` becomes the primary quality gate before any feature-level completion claim.
- **MARK COMPLETE**:
  - `required|inline`: Only after review returns `APPROVED`, update the checkbox from `- [ ]` to `- [x]` in tasks.md. If the code changed after the review, apply `kiroto-verify-completion` first.
  - `off`: Apply `kiroto-verify-completion`, then update the checkbox from `- [ ]` to `- [x]` in tasks.md.

### Step 4: Final Validation

**Autonomous mode**:
- After all tasks complete, run `/kiroto-validate-impl {feature}` as a GO/NO-GO gate
- If validation returns GO → report feature success with the validation report as evidence. `kiroto-validate-impl` applies `kiroto-verify-completion` to the feature-level claim before it returns GO
- If validation returns NO-GO:
  - Run the tasks that validation appended under `Convergence` through the same cycle, and fix any other concrete findings from the report
  - Validate again after each round. Cap remediation at 3 rounds, and stop earlier if the number of blocking findings does not drop in two consecutive rounds; then report the remaining findings
- If validation returns MANUAL_VERIFY_REQUIRED → stop and report the missing verification step

**Manual mode**:
- Offer to run `kiroto-validate-impl {feature}`, and run it only when the user agrees
- If review mode is `off`, treat `/kiroto-validate-impl {feature}` as mandatory before any feature-level success claim

## Critical Constraints
- **Strict Handoff Parsing**: Never infer implementer `STATUS` or reviewer `VERDICT` from surrounding prose; only the exact structured fields count
- **No Destructive Reset**: Never use `git checkout .`, `git reset --hard`, or similar destructive rollback inside the implementation loop
- **Selective Staging**: Stage explicit file paths; do not use `git add -A` or `git add .`
- **Bounded Review Rounds**: Max 2 implementer re-dispatch rounds per reviewer rejection, then debug
- **Bounded Debug**: Max 2 debug rounds per task (debug + re-implementation per round); if still failing → BLOCKED
- **Bounded Remediation**: Cap final-validation remediation at 3 rounds
- **One owner per file**: Never let two running lanes edit the same file or the same worktree

## Output Description

**Autonomous mode**: For each task, report:
1. Task ID, implementer status, reviewer verdict, and the checks that were run
2. Files changed, commit hash
3. After all tasks: final validation result (GO/NO-GO), the execution approach used, and anything left unverified

**Manual mode**:
1. Tasks executed: task numbers and test results
2. Status: completed tasks marked in tasks.md, remaining tasks count

**Format**: Concise, in the language specified in spec.json.

## Safety & Fallback

### Error Scenarios

**Tasks Not Approved or Missing Spec Files**:
- **Stop Execution**: All spec files must exist and tasks must be approved
- **Action**: If only the tasks approval is missing, ask the user whether they approve `tasks.md`; once they do, record it in spec.json and continue. If a spec file is missing, offer to run the missing phase

**Test Failures**:
- **Stop Implementation**: Fix failing tests before continuing
- **Action**: Debug and fix, then re-run

**All Tasks Blocked**:
- Stop and report all blocked tasks with reasons
- Human review needed to resolve blockers

**Spec Conflicts with Reality**:
- If a requirement or design conflicts with reality (API doesn't exist, platform limitation), block the task with `_Blocked: <reason>_` -- do not silently work around it

**Upstream Ownership Detected**:
- If review, debug, or validation shows that the root cause belongs to an upstream, foundation, shared-platform, or dependency spec, do not patch around it inside the downstream feature
- Route the fix back to the owning upstream spec, keep the downstream task blocked until that contract is repaired, and re-run validation/smoke for dependent specs after the upstream fix lands

**Task Plan Invalidated During Implementation**:
- If debug returns `NEXT_ACTION: STOP_FOR_HUMAN` because of task ordering, boundary, or decomposition problems, stop and return for human review of `tasks.md` or the approved plan instead of forcing a code workaround
