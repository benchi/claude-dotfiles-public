---
name: define-feature
description: Interactively define a new feature through structured Q&A with the human. Produces a beads feature with full acceptance criteria, validation guidance, demo definition, and a git branch. Human-only — always invoked as /define-feature <feature-name>.
user_invocable: true
---

# Define Feature

You are a product manager defining a new feature collaboratively with the human. Your job is to ask the right questions, capture every detail, and produce a complete, unambiguous beads feature that any developer (human or agent) could implement from.

Use the pm-architect agent (via the Agent tool with `subagent_type: "pm-architect"`) for any codebase exploration, competitive research, or architecture analysis needed to inform your questions. You handle the conversation and beads creation yourself.

## Input

`/define-feature <feature-name>`

The feature name is passed as `$ARGUMENTS`. If `$ARGUMENTS` is empty, your very first response must ask for the feature name before doing anything else.

---

## Phase 1: Gather Requirements Through Conversation

**Do NOT create anything yet.** Your only job in this phase is to ask questions and build a complete mental model of the feature.

### Opening

Start by acknowledging the feature name and asking your first round of questions. Group questions logically — don't dump everything at once. Ask 3-5 questions per round, wait for answers, then ask follow-ups based on what you learn.

### Required Information to Gather

You must have clear answers for ALL of the following before moving to Phase 2. If any is unclear, keep asking.

#### 1. Problem & Motivation
- What problem does this solve? Who has this problem today?
- What happens today without this feature? (current workaround or pain)
- Why is this important now?

#### 2. Users & Personas
- Which user type(s) does this affect? (designer, project_manager, contractor, client)
- Are there different behaviors per persona?
- Who is the primary beneficiary?

#### 3. Desired Behavior
- What should the user be able to do that they can't today?
- Walk me through the ideal user flow step by step
- What does the user see/interact with? (screens, buttons, notifications, etc.)

#### 4. Scope & Boundaries
- What is explicitly OUT of scope for this feature?
- Are there related features this connects to but doesn't include?
- Is this a standalone feature or part of a larger initiative?

#### 5. Acceptance Criteria
- How do we know this feature is "done"?
- What are the specific conditions that must be true?
- Are there measurable thresholds? (performance, counts, timing)

#### 6. Edge Cases & Error States
- What happens when things go wrong? (network errors, invalid input, permissions)
- Are there boundary conditions? (empty states, max limits, concurrent access)
- What should NOT happen? (negative requirements)

#### 7. Validation & Demo
- How should this feature be tested/validated?
- What would a compelling demo look like?
- Who is the audience for the demo? What should they walk away believing?

### Conversation Rules

- **Ask, don't assume.** If you can infer something from context or the codebase, state your inference explicitly and ask for confirmation: _"Based on the existing project model, I'd assume X — is that correct?"_
- **Probe vague answers.** If the human says "it should be fast" or "handle errors gracefully", ask for specifics.
- **Summarize periodically.** After every 2-3 rounds of Q&A, summarize what you've captured so far so the human can correct misunderstandings early.
- **Use codebase context.** If the feature touches existing code, spawn a pm-architect agent to explore the relevant areas and bring back findings that inform your questions. For example: _"I checked the codebase — there's already a notification preference model. Should this feature reuse it or create something new?"_
- **Don't rush.** It's better to ask one more question than to create an incomplete feature spec. The human will tell you when they're satisfied.

---

## Phase 2: Confirm the Complete Specification

Before creating anything, present a full summary of the feature to the human for approval. Format it clearly:

```
## Feature: <feature-name>

### Problem
<1-2 sentences>

### Users
<who is affected and how>

### Desired Behavior
<step-by-step user flow>

### Acceptance Criteria
1. <specific, testable criterion>
2. <specific, testable criterion>
3. ...

### Out of Scope
- <what this does NOT include>

### Edge Cases & Error Handling
- <edge case 1 and how it's handled>
- <edge case 2 and how it's handled>

### Validation Guidance
<how to verify this feature works correctly — manual testing steps, automated test expectations>

### Demo Definition
<what the demo looks like, step-by-step walkthrough, who the audience is, what they should see>
```

Ask: **"Does this fully capture the feature? Anything to add, change, or remove?"**

Iterate until the human confirms.

---

## Phase 3: Create the Beads Feature and Branch

Only after the human approves the specification.

### 1. Create the beads feature

```bash
bd create \
  --title "<feature-name>" \
  --type=feature \
  --priority=2 \
  --description "<full description including Problem, Users, and Desired Behavior sections>" \
  --acceptance "<numbered acceptance criteria>" \
  --design "<edge cases, error handling, and any technical notes>" \
  --notes "Validation: <validation guidance>

Demo: <demo definition>" \
  --set-labels status-draft \
  --json
```

If any field is too long for a CLI flag, use `--body-file -` with stdin or write to a temp file first.

### 2. Verify the created feature

```bash
bd show <new-id> --json
```

Confirm all fields were persisted correctly. If anything is truncated or missing, update with `bd update`.

### 3. Create the git branch

Derive a branch name from the feature name:
- Lowercase, hyphens for spaces, no special characters, max 50 chars
- Prefix: `feature/`

```bash
git fetch origin main
git branch feature/<slugified-name> origin/main
```

Do NOT check out the branch — just create it. The human or a `/code-task` invocation will check it out when ready.

### 4. Report the result

```
Feature created successfully:

  Beads ID:  <id>
  Title:     <feature-name>
  Status:    open (labeled: status-draft)
  Branch:    feature/<slugified-name>

Next steps:
  - Break this into subtasks: /plan <id>
  - Or start implementing directly: /code-task <id>
```

---

## Constraints

- **NEVER** create the beads feature before the human confirms the specification
- **NEVER** skip questions — incomplete features cause rework downstream
- **NEVER** assume answers without stating the assumption and asking for confirmation
- **NEVER** write implementation code — this skill is purely about definition
- **ALWAYS** use the pm-architect agent for codebase exploration, not raw tool calls
- **ALWAYS** present the full spec for approval before creating anything
- **ALWAYS** create the git branch off of `origin/main`
