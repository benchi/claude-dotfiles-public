---
name: code-task
description: Execute a beads story end-to-end — validate clarity, branch correctly, implement with TDD via coder-basic agent, and create a PR. Invocable by humans (/code-task <beads-id>) or by other agents.
user_invocable: true
---

# Code Task

Execute a single beads story from validation through to PR creation using the coder-basic agent.

**Input:** A beads issue ID (e.g., `design-build-abc`). Passed as `$ARGUMENTS`.

---

## Phase 1: Validate Story Clarity

### 1. Fetch the story

```bash
bd show $ARGUMENTS --json
```

### 2. Assess whether the story has sufficient detail to implement

Read the issue's `title`, `description`, `acceptance` (acceptance criteria), and `design` fields. The story is **implementation-ready** if ALL of the following are true:

- **Clear objective**: The title and description make it unambiguous what needs to be built or fixed
- **Defined scope**: It's clear what is in-scope and what is NOT (or the scope is small enough that boundaries are obvious)
- **Testable outcome**: There is enough information to write at least one meaningful test — either from explicit acceptance criteria or from a description specific enough to derive them
- **Technical feasibility**: There are no unresolved open questions that would block implementation (e.g., "TBD which API to use", "needs design review first")

### 3. If the story is NOT implementation-ready

**Do NOT proceed to Phase 2.** Instead:

1. Identify exactly what is missing or ambiguous
2. Communicate the gaps clearly. If invoked by another agent, return a structured failure:

```
CODE-TASK RESULT: BLOCKED
Story: <beads-id>
Reason: Story lacks sufficient detail for implementation
Gaps:
- <gap 1: e.g., "No acceptance criteria — unclear how to verify completion">
- <gap 2: e.g., "Description says 'handle edge cases' but doesn't specify which ones">
- <gap 3: e.g., "References 'the new API' but no endpoint design exists">

Action required: Update the story (bd update <id> --description "..." / --acceptance "...") with the missing details, then re-invoke /code-task <id>.
```

If invoked by a human, explain the gaps conversationally and ask them to update the story before re-running.

**STOP HERE** if the story is not ready. Do not attempt partial implementation.

---

## Phase 2: Determine Branching Strategy

### 1. Check if this story has a parent (epic/feature)

```bash
bd show $ARGUMENTS --json
```

Extract `parent_id` from the JSON output.

### 2. Branch accordingly

**If `parent_id` is null — standalone task:**

```bash
git fetch origin main
```

The base branch is `origin/main`. The new branch will be created off of it.

**If `parent_id` is set — part of an epic/feature:**

Determine the feature branch for the parent:

```bash
# Get the parent story title to derive the branch name
bd show <parent_id> --json
```

Check if a feature branch already exists for the parent:

```bash
git fetch origin
git branch -r | grep -i "feature/" | head -20
```

Look for a remote branch that corresponds to the parent epic/feature. Common patterns:
- `feature/<parent-short-name>`
- `feature/<parent-id>`

**If a parent feature branch exists**, use it as the base:
```bash
git fetch origin <parent-branch>
```
Base branch = `origin/<parent-branch>`

**If no parent feature branch exists**, fall back to `origin/main` as the base. Note this in the PR description.

### 3. Derive the task branch name

Create a short, descriptive branch name from the story title:
- Slugify the title: lowercase, hyphens for spaces, remove special characters, max 50 chars
- Prefix with the appropriate type based on `issue_type`:
  - `feature/` for features
  - `fix/` for bugs
  - `task/` for tasks or chores
  - `refactor/` for refactors

Example: story "Add email verification to registration" becomes `feature/add-email-verification-to-registration`

### 4. Create the branch

```bash
git checkout -b <task-branch> <base-branch>
```

---

## Phase 3: Implement with coder-basic

### 1. Claim the story

```bash
bd update $ARGUMENTS --status=in_progress
```

### 2. Spawn coder-basic agent

Use the Agent tool with `subagent_type: "coder-basic"`:

```
You are implementing a beads story. Follow the coder-basic workflow strictly (TDD, quality gates, etc.) but do NOT create a branch — you are already on the correct branch.

STORY ID: <beads-id>
STORY TITLE: <title>
STORY DESCRIPTION:
<full description>

ACCEPTANCE CRITERIA:
<acceptance criteria, or "Derived from description — see below">

BRANCH: <task-branch> (already checked out — do NOT create a new branch)
PROJECT ROOT: <cwd>

IMPLEMENTATION INSTRUCTIONS:
1. Read CLAUDE.md for project conventions
2. Explore relevant code to understand existing patterns
3. Write failing tests FIRST based on the acceptance criteria
4. Implement the minimum code to make tests pass
5. Run ALL quality gates: tests, linting, type checking
6. Commit your work with a descriptive message referencing the story ID

Do NOT:
- Create or switch branches
- Push to remote
- Modify beads issues
- Create PRs

Report your outcome:

IMPLEMENTATION RESULT: SUCCESS
Story: <beads-id>
Commits: <list of commit hashes>
Files changed: <list>
Tests added: <count>
Summary: <1-2 sentences>

Or on failure:

IMPLEMENTATION RESULT: FAILURE
Story: <beads-id>
Error: <what went wrong>
Details: <explanation>
```

### 3. Handle the result

**On SUCCESS:** Proceed to Phase 4.

**On FAILURE:**
- If the error is a code issue: attempt one retry with the error context included in the prompt
- If the error is a missing dependency, unclear requirement, or environment issue: report failure and stop

```
CODE-TASK RESULT: FAILED
Story: <beads-id>
Phase: Implementation
Error: <summary>
Details: <what the coder-basic agent reported>
```

---

## Phase 4: Create PR

### 1. Push the branch

```bash
git push -u origin <task-branch>
```

### 2. Determine PR target

- If standalone (no parent feature branch): target `main`
- If part of epic with a feature branch: target `<parent-branch>`

### 3. Create the PR

```bash
gh pr create \
  --base <target-branch> \
  --title "<type>(<scope>): <short story title>" \
  --body "$(cat <<'EOF'
## Summary
<1-3 bullet points describing what was implemented>

## Story
Closes beads story: `<beads-id>` — <story title>

## Changes
<list of significant changes by area (backend, frontend, etc.)>

## Test plan
- [x] Unit tests added and passing
- [x] Linting passes
- [x] Type checking passes
- [ ] <any manual verification steps>

Generated with Claude Code
EOF
)"
```

### 4. Update the story

```bash
bd update $ARGUMENTS --set-labels status-in-pr
```

### 5. Report success

```
CODE-TASK RESULT: SUCCESS
Story: <beads-id>
Branch: <task-branch>
PR: <pr-url>
Target: <target-branch>
Summary: <1-2 sentences>
```

---

## Error Handling Summary

| Phase | Failure Mode | Action |
|-------|-------------|--------|
| 1. Validate | Story lacks detail | STOP — demand clarification |
| 2. Branch | Git errors | Report and stop |
| 3. Implement | Tests won't pass | Retry once, then report failure |
| 3. Implement | Lint/type errors | Retry once, then report failure |
| 4. PR | Push rejected | Check if branch exists, force-push if safe, or report |
| 4. PR | gh CLI error | Report and provide manual PR instructions |

## Anti-Patterns

- Implementing a story without sufficient detail — always validate first
- Branching from main when a parent feature branch exists
- Skipping TDD — tests MUST be written before implementation
- Creating a PR with failing tests or lint errors
- Modifying code outside the scope of the story
- Amending commits from previous work — always create NEW commits
