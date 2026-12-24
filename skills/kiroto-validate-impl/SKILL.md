---
name: kiroto-validate-impl
description: Validate feature-level integration after all tasks are implemented. Checks cross-task consistency, full test suite, and overall spec coverage.
allowed-tools: Read, Edit, Bash, Grep, Glob, Agent
argument-hint: <feature-name> [task-numbers]
---

# kiroto-validate-impl Skill

## Role
Individual tasks are usually reviewed during implementation. Your job is to catch problems that only become visible when looking across all tasks together.

Boundary terminology continuity:
- discovery identifies `Boundary Candidates`
- design fixes `Boundary Commitments`
- tasks constrain execution with `_Boundary:_`
- feature validation checks for cross-task `Boundary Violations`

## Core Mission
- **Success Criteria**:
  - All executable tasks marked `[x]` in tasks.md (a major task counts as done when all of its sub-tasks are). Sub-tasks marked `- [ ]*` are deferred tests: they do not count as unfinished, but the report lists them
  - Every requirement is met by the current code, whatever the checkboxes say
  - The new behavior was exercised, not only compiled and unit-tested
  - Full test suite passes (not just per-task tests)
  - Cross-task integration works (data flows between components, interfaces match)
  - Requirements coverage is complete across all tasks (no gaps between tasks)
  - Design structure is reflected end-to-end (not just per-component)
  - No orphaned code, conflicting implementations, integration seams, or boundary spillover

## What This Skill Does NOT Do
This skill is not a full replacement for task-local review during `/kiroto-impl`. This skill does **not** re-check:
- Task-level review details such as RED evidence and per-task diffs
- Per-file reality checks (mock/stub detection)
- Code style

This skill's main questions are: does the current code meet the whole approved spec, and when the completed tasks are viewed together, do they still respect the designed boundary seams and dependency direction?

## Execution Steps

### Step 1: Detect Validation Target

**If no arguments provided**:
- Parse conversation history for `/kiroto-impl` commands to detect recently implemented features and tasks
- Scan `docs/specs/` for features with completed tasks `[x]`
- Report detected implementations (e.g., "user-auth: 1.1, 1.2, 1.3")

**If feature provided** (feature specified, tasks empty):
- Use specified feature
- Detect all completed tasks `[x]` in `docs/specs/{feature}/tasks.md`

**If both feature and tasks provided** (explicit mode):
- Validate specified feature and tasks only (e.g., `user-auth 1.1,1.2`)

### Step 2: Gather Context

Reuse steering/spec context already available from conversation; load missing context below for each detected feature.
Always do the skill selection item in this list, even when the rest of the context is already available:
- Read `docs/specs/<feature>/spec.json` for metadata
- Read `docs/specs/<feature>/requirements.md` for requirements
- Read `docs/specs/<feature>/design.md` for design structure
- Read `docs/specs/<feature>/tasks.md` for task list and Implementation Notes
- Core steering context: `product.md`, `tech.md`, `structure.md`
- Additional steering files only when directly relevant to the validated boundaries, runtime prerequisites, integrations, domain rules, security/performance constraints, or team conventions that affect the GO/NO-GO call
- Use explicitly requested skills and task-relevant local skills/playbooks, including design, accessibility, and UX. Select by description and read only needed guidance, even for small tasks; preserve required checks and host/project rules.

**Discover canonical validation commands**:
- Inspect repository-local sources of truth in this order: project scripts/manifests (`package.json`, `pyproject.toml`, `go.mod`, `Cargo.toml`, app manifests), task runners (`Makefile`, `justfile`), CI/workflow files, existing e2e/integration configs, then `README*`
- Derive a feature-level validation set for this repo: `TEST_COMMANDS`, `BUILD_COMMANDS`, and `SMOKE_COMMANDS`
- Prefer commands already used by repo automation over ad hoc shell pipelines
- For `SMOKE_COMMANDS`, choose the lightest trustworthy runtime-liveness check for the app shape (for example: root URL load, Electron launch, CLI `--help`, service health endpoint, mobile simulator/e2e harness if one already exists)
- If multiple candidates exist, prefer the command with the smallest setup cost that still exercises the real built artifact
- Read `${CLAUDE_PLUGIN_ROOT}/rules/verification.md` and choose how to exercise this feature's behavior. The commands above are the starting point, not the limit

### Step 3: Execute Integration Validation

#### Subagent Dispatch (parallel)

The following validation dimensions are independent and can be dispatched as **subagents** via the Agent tool. The agent should decide the optimal decomposition based on feature scope — split, merge, or skip subagents as appropriate, using `${CLAUDE_PLUGIN_ROOT}/rules/parallel-work.md`. Use `kiroto:kiroto-reviewer` for checks that only read and run, and pass it the paths it needs. Each subagent returns a **structured findings summary** to keep the main context clean for GO/NO-GO synthesis.

**Typical validation dimensions** (adjust as appropriate):
- **Test execution**: Run the complete test suite, report pass/fail with details
- **Requirements coverage**: Build requirements → implementation matrix, report gaps
- **Design alignment**: Verify architecture matches design.md, report drift and dependency violations
- **Cross-task integration**: Verify data flows, API contracts, shared state consistency

For simple features (few tasks, small scope), run checks in main context without subagent dispatch.

If the implementation run explicitly skipped task-local review (for example `--review off`), tighten scrutiny on obvious task-level gaps that surface during integration validation and call out that reduced review coverage in the report.

#### Mechanical Checks (run commands, use results)

These checks apply at the feature level. Use command output as the primary signal.

**A. Full Test Suite**
- Run the discovered canonical full-test command. Use the exit code.
- If tests fail → NO-GO. No judgment needed.
- If the canonical test command cannot be identified → `MANUAL_VERIFY_REQUIRED`

**B. Residual TBD/TODO/FIXME**
- Run: `grep -rn "TBD\|TODO\|FIXME\|HACK\|XXX" <files-in-feature-boundary>`
- If matches found that were introduced by this feature → flag as Warning

**C. Residual Hardcoded Secrets**
- Find secret-like names that are given a quoted value with `=` or `:`. This command masks the values, so they do not end up in the transcript:
  ```bash
  grep -rnioE "(password|passwd|secret|token|api[_-]?key|access[_-]?key|private[_-]?key)[a-z0-9_-]*['\"]?[[:space:]]*(:[^=,;:'\"]*)?(:=|=>|[:=])[[:space:]]*['\"][^'\"]+['\"]" <files-in-feature-boundary> | sed -E "s/([:=]>?[[:space:]]*['\"])[^'\"]+/\1***/"
  ```
- Judge each match by its name and the code around it. A real credential → flag as Critical and return `NO-GO`. A placeholder, a test fixture, a label or message, or the name of a secret or environment variable → not a finding
- Report the file and line only. Never print or quote the value

**D. Runtime Liveness (Smoke Boot)**
- Run the discovered canonical smoke command that proves the built artifact actually starts and reaches its first usable state.
- Examples if relevant: open the root URL in a headless browser and require zero boot-time console errors; launch Electron and wait for the main process ready signal and first renderer load; run a CLI with `--help`; start a service and hit its health endpoint.
- If boot produces a runtime crash, unhandled exception, module-load failure, native ABI mismatch, or missing required env/config → NO-GO.
- If no trustworthy smoke command can be identified, or the required runtime environment is unavailable → `MANUAL_VERIFY_REQUIRED`

**D.5 Behavior Check**
- Exercise the main flows of this feature the way its user or caller would, with the method that fits the project and the change (see the verification guide).
- Cover the main path of each requirement and the failure paths that matter most.
- If a main flow fails → NO-GO. If it cannot be exercised here → `MANUAL_VERIFY_REQUIRED` with the exact steps for a person to run.

#### Judgment Checks (read code, compare to spec)

**E. Cross-Task Integration**
- Identify where tasks share interfaces, data models, or API contracts
- Verify that Task A's output format matches Task B's expected input
- Check for conflicting assumptions between tasks (naming conventions, error codes, data shapes)
- Verify shared state (database schemas, config, environment) is consistent across tasks
- Verify integration work happens at the intended seams rather than by leaking one boundary's behavior into another

**F. Requirements Coverage Gaps**
- Map every requirement section to at least one completed task
- Identify requirements that no single task fully covers (cross-cutting requirements)
- Identify requirements partially covered by multiple tasks but not fully by any
- Use the original section numbering from `requirements.md`; do NOT invent `REQ-*` aliases

**G. Design End-to-End Alignment**
- Verify the overall component graph matches design.md
- Check that integration patterns (event flow, API boundaries, dependency injection) work as designed
- Verify dependency direction follows design.md's architecture (no upward imports)
- Verify File Structure Plan matches the actual file layout
- Identify any architectural drift from the original design
- Use the original section numbering from `design.md`

**G.5 Boundary Audit**
- Compare completed work against the design's `Boundary Commitments`, `Out of Boundary`, `Allowed Dependencies`, and `Revalidation Triggers`
- Identify cross-task spillover where one area quietly absorbed another boundary's responsibility
- Identify downstream-specific workarounds embedded upstream "to make integration easier"
- Identify new hidden dependencies or shared ownership that were not declared in the design
- If a revalidation trigger fired, verify the affected adjacent specs or integration points were actually re-checked

**H. Blocked Tasks & Implementation Notes**
- Check for any tasks still marked `_Blocked:_` — report why and assess impact on feature completeness
- Review `## Implementation Notes` in tasks.md for cross-cutting insights that need attention

**I. Convergence (current code against the spec)**
- Checked boxes are claims, not evidence. For every acceptance criterion in `requirements.md` and every decision in `design.md`, find the code and the check that satisfy it.
- Classify each gap: `missing` (no code), `partial` (does not fully satisfy it), `contradicts` (conflicts with the spec), `unrequested` (not in the spec).
- Report only gaps that affect correctness or the approved spec. Skip style.
- A check that the plan deferred with `- [ ]*` is not a gap. List it under `DEFERRED_TESTS`.

### Step 3.5: Append Remaining Work

When the checks above find `missing`, `partial`, or `contradicts` gaps that belong to this feature, append them to the end of the task list in `tasks.md`, before `## Implementation Notes`, so `/kiroto-impl` can finish them:

- Add one new major task named `Convergence`, with the next unused number, and one sub-task per gap. Follow the format of the existing tasks, including the observable completion bullet, `_Boundary:_`, and `_Requirements:_`
- Start each sub-task with its gap type, and do not repeat a gap that an open task already covers
- Only append. Do not edit, renumber, reopen, or delete existing tasks, and do not change `requirements.md`, `design.md`, or application code
- If nothing remains, leave `tasks.md` unchanged
- List `unrequested` work in the report for the user to decide. Do not append a task for it
- If a gap shows that the requirements or design are wrong, stop and return it to the user instead of appending a task

### Step 4: Generate Report

Before returning `GO`, apply the `kiroto-verify-completion` protocol to the feature-level claim. Tests alone are insufficient: include full-suite, runtime liveness, coverage, integration, design-alignment, and blocked-task status in the evidence.

Classify concrete failures by ownership before writing remediation:
- `LOCAL` if the defect belongs to the feature being validated
- `UPSTREAM` if the root cause belongs to a dependency, foundation, shared platform, or earlier spec
- `UNCLEAR` if ownership cannot be established from the available evidence

If ownership is `UPSTREAM`, do not collapse the issue into local remediation for this feature. Name the owning upstream spec and explain which dependent specs should be revalidated after that upstream fix lands.

Provide summary in the language specified in spec.json:

```
## Validation Report
- DECISION: GO | NO-GO | MANUAL_VERIFY_REQUIRED
- MECHANICAL_RESULTS:
  - Tests: PASS | FAIL (command and exit code)
  - TBD/TODO grep: CLEAN | <count> matches
  - Hardcoded secrets: CLEAN | <file:line of each real value, never the value itself>
  - Smoke boot: PASS | FAIL | MANUAL_REQUIRED
  - Behavior check: PASS | FAIL | MANUAL_REQUIRED (method and evidence)
- INTEGRATION:
  - Cross-task contracts: <status>
  - Shared state consistency: <status>
  - Boundary audit: <status>
- COVERAGE:
  - Requirements mapped: <X/Y sections covered>
  - Coverage gaps: <list of uncovered requirement sections>
  - Convergence: <gap count by type, and the task numbers appended>
- DESIGN:
  - Architecture drift: <findings>
  - Dependency direction: <violations if any>
  - File Structure Plan vs actual: <match/mismatch>
- OWNERSHIP: LOCAL | UPSTREAM | UNCLEAR
- UPSTREAM_SPEC: <feature-name | N/A>
- BLOCKED_TASKS: <list and impact assessment>
- DEFERRED_TESTS: <numbers of the `- [ ]*` sub-tasks that were not run | NONE>
- REMEDIATION: <if NO-GO: specific, actionable steps to fix each issue>
```

If NO-GO, REMEDIATION is mandatory — identify the exact issue and what needs to change. Vague feedback is not acceptable.

## Important Constraints
- **Strict Final Gate**: Return `GO` only when all integration checks passed; return `NO-GO` for concrete failures and `MANUAL_VERIFY_REQUIRED` when mandatory validation could not be completed
- **Boundary integrity over convenience**: Do not return `GO` if the feature only works by smearing responsibilities across boundaries, even when tests pass

## Safety & Fallback

### Error Scenarios
- **No Implementation Found**: If no `[x]` tasks found, report "No implementations detected"
- **Test Command Unknown**: Return `MANUAL_VERIFY_REQUIRED` and explain which validation command is missing; do not return `GO`
- **Missing Spec Files**: Stop with error if spec.json/requirements.md/design.md missing

### Next Steps Guidance

**If GO Decision**:
- Feature validated end-to-end and ready for deployment or next feature

**If NO-GO Decision**:
- Address issues listed in REMEDIATION
- Re-run `/kiroto-impl {feature}` to finish the appended `Convergence` tasks, or `/kiroto-impl {feature} [tasks]` for targeted fixes
- Re-validate with `/kiroto-validate-impl {feature}`

**If MANUAL_VERIFY_REQUIRED**:
- Do not treat the feature as complete
- Provide the exact missing validation step or environment prerequisite
