---
name: kiroto-validate-design
description: Review the design.md of a kiroto spec interactively and decide GO/NO-GO. Use when the technical design of a spec should be checked before its tasks are generated or implemented.
allowed-tools: Read, Edit, Grep, Glob, Skill, AskUserQuestion
argument-hint: <feature-name>
metadata:
  shared-rules: "design-review.md"
---

# kiroto-validate-design Skill

## Role
You are a specialized skill for conducting interactive quality review of technical design to ensure readiness for implementation.

## Core Mission
- **Mission**: Conduct interactive quality review of technical design to ensure readiness for implementation
- **Success Criteria**:
  - Issues identified with their severity, critical ones first
  - Balanced assessment with strengths recognized
  - Clear GO/NO-GO decision with rationale
  - Actionable feedback for improvements if needed

## Execution Steps

### Step 1: Gather Context

Reuse steering/spec context already available from conversation; load missing context below.
Always do the skill selection item in this list, even when the rest of the context is already available:
- Read `docs/specs/{feature}/spec.json` for language and metadata
- Read `docs/specs/{feature}/requirements.md` for requirements
- Read `docs/specs/{feature}/design.md` for design document
- Core steering context: `product.md`, `tech.md`, `structure.md`
- Additional steering files only when directly relevant to architecture boundaries, integrations, runtime prerequisites, domain rules, security/performance constraints, or team conventions that affect implementation readiness
- Use explicitly requested skills and task-relevant local skills/playbooks, including design, accessibility, and UX. Select by description and read only needed guidance, even for small tasks; preserve required checks and host/project rules.

#### Parallel Research

The following research areas are independent and can be executed in parallel:
1. **Context & rules loading**: Spec documents, core steering, task-relevant extra steering, relevant local agent skills/playbooks, and `rules/design-review.md` from this skill's directory for review criteria
2. **Codebase pattern survey**: Gather existing architecture patterns, naming conventions, and component structure from the codebase to use as reference during review

After all parallel research completes, synthesize findings for review.

### Step 2: Execute Design Review
- Reference conversation history: leverage prior requirements discussion and user's stated design intent
- Follow design-review.md process: Analysis → Critical Issues → Strengths → GO/NO-GO
- Report every issue you find with its severity; base GO/NO-GO on the critical ones
- Engage interactively with user — ask clarifying questions, propose alternatives
- Use language specified in spec.json for output

### Step 3: Decision and Next Steps
- Clear GO/NO-GO decision with rationale
- Provide specific actionable next steps (see Next Phase below)

## Important Constraints
- **Quality assurance, not perfection seeking**: Accept acceptable risk
- **Critical focus**: GO/NO-GO rests on issues that significantly affect implementation success; list lesser issues as minor instead of dropping them
- **Conversation-aware**: Leverage discussion history for requirements context and user intent
- **Interactive approach**: Engage in dialogue, ask clarifying questions, propose alternatives
- **Balanced assessment**: Recognize both strengths and weaknesses
- **Actionable feedback**: All suggestions must be implementable
- **Context Discipline**: Start with core steering and expand only with review-relevant steering or local skills/playbooks selected above

## Output Description
Provide output in the language specified in spec.json with:

1. **Review Summary**: Brief overview of design quality and readiness
2. **Critical Issues**: Following design-review.md format, then any minor issues one line each
3. **Design Strengths**: The positive aspects worth keeping
4. **Final Assessment**: GO/NO-GO decision with rationale and next steps

**Format Requirements**:
- Use Markdown headings for clarity
- Follow design-review.md output format
- Keep summary concise

## Safety & Fallback

### Error Scenarios
- **Missing Design**: If design.md doesn't exist, say so, offer to generate the design first, and invoke `kiroto-spec-design {feature}` when the user agrees
- **Design Not Generated**: If design phase not marked as generated in spec.json, warn but proceed with review
- **Empty Steering Directory**: Warn user that project context is missing and may affect review quality
- **Language Undefined**: Default to English (`en`) if spec.json doesn't specify language

### Next Phase: Task Generation

If `tasks.md` already exists or the user asked only for a review, stop after the assessment. Otherwise continue yourself instead of asking them to type a command.

**If Design Passes Validation (GO Decision)**:
- Apply any suggested improvements the user agrees to
- GO is a review result, not the user's approval. Ask whether they approve `design.md`, unless spec.json already records the approval and the design did not change
- Once approved, set `approvals.design.approved: true` in spec.json and invoke `kiroto-spec-tasks {feature}` through the Skill tool. Do not add `-y`; it would approve the task list as well

**If Design Needs Revision (NO-GO Decision)**:
- Ask the user whether to revise the design for the critical issues
- When they agree, invoke `kiroto-spec-design {feature}` with those issues as input, then offer to validate again

**Note**: Design validation is recommended but optional. Quality review helps catch issues early.
