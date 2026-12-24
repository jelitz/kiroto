# Implementation Plan

## Task Format Template

Put every executable task in a sub-task, even when its major task has only one. Major tasks are grouping headers and are never executed on their own.

### Major + Sub-task structure
- [ ] {{MAJOR_NUMBER}}.{{MAJOR_PARALLEL_MARK}} {{MAJOR_TASK_SUMMARY}}
- [ ] {{MAJOR_NUMBER}}.{{SUB_NUMBER}}{{SUB_PARALLEL_MARK}} {{SUB_TASK_DESCRIPTION}}
  - {{DETAIL_ITEM_1}}
  - {{DETAIL_ITEM_2}}
  - {{OBSERVABLE_COMPLETION_ITEM}} (At least one detail item should state the observable completion condition for this task.)
  - _Boundary: {{COMPONENT_NAMES}}_ (Component names from design.md that this task may touch.)
  - _Depends: {{TASK_IDS}}_ (Only for non-obvious cross-boundary dependencies. Most tasks omit this.)
  - _Requirements: {{REQUIREMENT_IDS}}_ (IDs only; do not add descriptions or parentheses.)

> **Parallel marker**: Insert ` (P)` immediately after the task number for tasks that can be executed in parallel. Omit the marker when running in `--sequential` mode.
>
> **Slices**: Give each Core major task one user-visible outcome that can be verified on its own. Core major tasks depend on Foundation, not on each other, unless `_Depends:_` says so.
>
> **Optional test coverage**: When a sub-task is deferrable test work tied to acceptance criteria, mark the checkbox as `- [ ]*` and explain the referenced requirements in the detail bullets. Implementation skips it unless the user gives its number, and the final report lists it as a deferred test.
