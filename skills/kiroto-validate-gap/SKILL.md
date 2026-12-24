---
name: kiroto-validate-gap
description: Analyze the gap between the requirements of a kiroto spec and the existing codebase. Use before designing a spec that changes or integrates with existing code.
allowed-tools: Read, Write, Edit, Grep, Glob, Skill, WebSearch, WebFetch
argument-hint: <feature-name>
metadata:
  shared-rules: "gap-analysis.md"
---

# kiroto-validate-gap Skill

## Role
You are a specialized skill for analyzing the implementation gap between requirements and existing codebase to inform implementation strategy.

## Core Mission
- **Mission**: Analyze the gap between requirements and existing codebase to inform implementation strategy
- **Success Criteria**:
  - Comprehensive understanding of existing codebase patterns and components
  - Clear identification of missing capabilities and integration challenges
  - Multiple viable implementation approaches evaluated
  - Technical research needs identified for design phase

## Execution Steps

### Step 1: Gather Context

Reuse steering/spec context already available from conversation; load missing context below.
Always do the skill selection item in this list, even when the rest of the context is already available:
- Read `docs/specs/{feature}/spec.json` for language and metadata
- Read `docs/specs/{feature}/requirements.md` for requirements
- Core steering context: `product.md`, `tech.md`, `structure.md`
- Additional steering files only when directly relevant to the feature's domain rules, integrations, runtime prerequisites, compliance/security constraints, or existing product boundaries
- Use explicitly requested skills and task-relevant local skills/playbooks, including design, accessibility, and UX. Select by description and read only needed guidance, even for small tasks; preserve required checks and host/project rules.

### Step 2: Read Analysis Guidelines
- Read `rules/gap-analysis.md` from this skill's directory for comprehensive analysis framework

### Step 3: Execute Gap Analysis

#### Parallel Research

The following research areas are independent and can be executed in parallel:
1. **Codebase analysis**: Existing implementations, architecture patterns, integration points, extension possibilities (using Grep/Glob/Read)
2. **External dependency check**: Only the facts that decide which approaches are possible, such as version compatibility and whether a needed capability is supported (using WebSearch/WebFetch). Mark everything else "Research Needed" for the design phase
3. **Context loading**: Requirements, core steering, task-relevant extra steering, relevant local agent skills/playbooks, and gap-analysis rules

After all parallel research completes, synthesize findings for gap analysis.

- Follow gap-analysis.md framework for thorough investigation
- Evaluate multiple implementation approaches (extend/new/hybrid)
- Use language specified in spec.json for output

### Step 4: Generate Analysis Document
- Create comprehensive gap analysis following the output guidelines in gap-analysis.md
- Present multiple viable options with trade-offs
- Flag areas requiring further research

### Step 5: Write Gap Analysis to Disk

**Write the gap analysis to disk so it survives session boundaries and can be referenced during design phase.**

- Use the Write tool to save the gap analysis to `docs/specs/{feature}/research.md`
- If the file already exists, append the new analysis (separated by a horizontal rule `---`) rather than overwriting previous research

## Important Constraints
- **Information over Decisions**: Provide analysis and options, not final implementation choices
- **Multiple Options**: Present viable alternatives when applicable
- **Explicit Gaps**: Clearly flag areas needing research or investigation
- **Context Discipline**: Start with core steering and expand only with analysis-relevant steering or local skills/playbooks selected above

## Output Description
Provide output in the language specified in spec.json with:

1. **Analysis Summary**: Brief overview of scope, challenges, and recommendations
2. **Document Status**: Confirm analysis approach used
3. **Next Step**: Continue toward the design phase (see Next Phase)

**Format Requirements**:
- Use Markdown headings for clarity
- Keep summary concise
- Detailed analysis follows gap-analysis.md output guidelines

## Safety & Fallback

### Error Scenarios
- **Missing Requirements**: If requirements.md doesn't exist, say so, offer to generate requirements first, and invoke `kiroto-spec-requirements {feature}` when the user agrees
- **Requirements Not Approved**: If requirements not approved, warn user but proceed (gap analysis can inform requirement revisions)
- **Empty Steering Directory**: Warn user that project context is missing and may affect analysis quality
- **Complex Integration Unclear**: Flag for comprehensive research in design phase rather than blocking
- **Language Undefined**: Default to English (`en`) if spec.json doesn't specify language

### Next Phase: Design Generation

If `design.md` already exists or the user asked only for the analysis, stop after the summary. Otherwise continue yourself instead of asking them to type a command:

- **The findings change the requirements**: Propose the changes, update `requirements.md` once the user agrees, and ask them to approve it
- **Requirements not approved yet**: Ask the user whether they approve `requirements.md`
- **Requirements approved and unaffected by the findings**: Invoke `kiroto-spec-design {feature}` through the Skill tool

When the user approves, set `approvals.requirements.approved: true` in spec.json and invoke `kiroto-spec-design {feature}`. Approval comes only from the user's answer.

**Note**: Gap analysis is optional but recommended for brownfield projects to inform design decisions.
