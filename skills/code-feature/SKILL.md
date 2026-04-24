---
name: code-feature
description: Implement an entire feature end-to-end — triage subtasks, orchestrate parallel implementation via worktrees, review and merge PRs into the feature branch, and open a final PR to main. Invocable by humans (/code-feature <feature-id>) or agents (feature ID required).
user_invocable: true
---

# Code Feature

Implement a complete `status-ready` feature by orchestrating subtask implementation in parallel using git worktrees, reviewing and merging each PR into the feature branch, and delivering a final PR to main with all requirements met and a demo available.

**Input:** `$ARGUMENTS` is a beads feature ID. If empty and invoked by a human, list `status-ready` features to choose from. If invoked by an agent, the feature ID is required.

---

## Phase 0: Resolve the Feature

### If `$ARGUMENTS` is empty (human invocation)

```bash
bd list --label status-ready --type feature --json
```

Present the list and ask the user to pick. Do not proceed until selected.

### If `$ARGUMENTS` is provided

```bash
bd show $ARGUMENTS --json
```

Verify it exists and is a feature. Fetch the full details: title, description, acceptance criteria, design notes, and labels.

### Gather context

```bash
# Fetch all subtasks
bd children <feature-id> --json

# Read architecture docs if they exist
ls docs/<feature-slug>/ 2>/dev/null
```

Store:
- `FEATURE_ID`, `FEATURE_TITLE`, full description, acceptance criteria
- `FEATURE_BRANCH` — the feature branch name (find it via `git branch -r | grep feature/`)
- All subtask IDs, titles, descriptions, dependencies, and statuses
- Architecture document contents (architecture.md, data-models.md, api-design.md, implementation-plan.md)

---

## Phase 1: Setup Feature Branch and Worktree Infrastructure

### 1. Ensure the feature branch exists and is up to date

```bash
git fetch origin
git checkout <feature-branch>
git pull origin <feature-branch>
```

### 2. Install dependencies in the main checkout

```bash
cd backend && pip install -e ".[dev]" && cd ..
cd frontend && npm install && cd ..
```

### 3. Claim the feature

```bash
bd update <feature-id> --set-labels status-wip
```

---

## Phase 2: Triage Subtasks

### 1. Classify each subtask

For each subtask, determine its complexity tier:

**Tier 1 — coder-basic (via /code-task):**
- Touches a single layer (only backend OR only frontend)
- Clear, bounded scope (one model, one endpoint, one component)
- No architectural decisions needed
- No cross-cutting concerns
- Examples: "Add a new model", "Create a CRUD endpoint", "Build a form component"

**Tier 2 — coder-advanced (direct subagent):**
- Spans multiple layers (backend + frontend together)
- Requires architectural judgment or integration work
- Touches shared infrastructure (auth, middleware, config)
- Complex business logic with multiple edge cases
- Integration testing or demo creation stories
- Examples: "Integration tests for full flow", "Permission-gated API + UI", "Demo creation"

### 2. Build the execution plan

Using the beads dependency graph, group subtasks into **waves** — sets of tasks that can run in parallel because they have no dependencies on each other.

```bash
# View the dependency graph
bd graph <feature-id>

# Check which subtasks are currently unblocked
bd children <feature-id> --json
# Filter for tasks whose dependencies are all closed
```

**Wave construction rules:**
- Wave 1: All subtasks with zero unresolved dependencies (starting points)
- Wave 2: All subtasks whose only dependencies are in Wave 1
- Wave N: All subtasks whose dependencies are all in Waves 1 through N-1
- Tasks within the same wave CAN run in parallel
- Tasks in later waves MUST wait for their dependencies to complete

### 3. Analyze file overlap within each wave

Before parallelizing tasks in a wave, check for file conflicts:

```bash
# For each pair of tasks in the same wave, compare their likely file footprint
# based on the description and architecture docs
```

If two tasks in the same wave touch the same files, serialize them — move one to the next wave or add a dependency:
```bash
bd dep add <later-task> <earlier-task>
```

---

## Phase 3: Implement in Waves

Process one wave at a time. Within each wave, run tasks in parallel using worktrees.

### For each wave:

#### Step 1: Create worktrees for parallel tasks

For each task in the current wave, create a worktree branched from the feature branch:

```bash
# Ensure feature branch is up to date with all previous merges
git checkout <feature-branch>
git pull origin <feature-branch>

# Create task branch and worktree
git branch <task-branch> <feature-branch>
git worktree add ../design-build-<task-slug> <task-branch>

# Install dependencies in the worktree
cd ../design-build-<task-slug>
cd backend && pip install -e ".[dev]" && cd ..
cd frontend && npm install && cd ..
cd /Users/laurentbenchimol/dev/design-build
```

Task branch naming: `<feature-slug>/<task-slug>` (e.g., `feature/notifications/model-email-preference`)

#### Step 2: Spawn implementation subagents in parallel

**For Tier 1 tasks (coder-basic via code-task pattern):**

Spawn a subagent with `subagent_type: "coder-basic"`:

```
You are implementing a beads story as part of a larger feature. Follow the coder-basic workflow strictly (TDD, quality gates).

FEATURE CONTEXT:
  Feature: <feature-id> — <feature-title>
  Feature description: <summary of the feature>
  Architecture docs: Read docs/<feature-slug>/ in the worktree for full context

STORY: <story-id>
TITLE: <story-title>
DESCRIPTION:
<full story description>

ACCEPTANCE CRITERIA:
<story acceptance criteria>

WORKTREE: ../design-build-<task-slug>
BRANCH: <task-branch> (already checked out in the worktree)

INSTRUCTIONS:
1. Work ONLY in the worktree path above
2. Read CLAUDE.md for project conventions
3. Read the architecture docs in docs/<feature-slug>/ for design context
4. Write failing tests FIRST
5. Implement the minimum code to make tests pass
6. Run ALL quality gates: tests, linting, type checking
7. Commit your work with a descriptive message referencing <story-id>
8. Push the branch: git push -u origin <task-branch>

Do NOT:
- Create or switch branches
- Modify beads issues
- Create PRs
- Work outside the worktree

IMPLEMENTATION RESULT: SUCCESS
Story: <story-id>
Commits: <list of commit hashes>
Files changed: <list>
Tests added: <count>
Summary: <1-2 sentences>

Or:

IMPLEMENTATION RESULT: FAILURE
Story: <story-id>
Error: <what went wrong>
Details: <explanation>
```

**For Tier 2 tasks (coder-advanced):**

Spawn a subagent with `subagent_type: "coder-advanced"`:

Same prompt as above but with additional context:

```
You are implementing a complex story that may span multiple layers or require architectural judgment.

FEATURE CONTEXT:
  Feature: <feature-id> — <feature-title>
  Feature description: <full feature description>
  Acceptance criteria: <feature-level acceptance criteria>
  Architecture docs: Read docs/<feature-slug>/ in the worktree for full context

STORY: <story-id>
TITLE: <story-title>
DESCRIPTION:
<full story description>

ACCEPTANCE CRITERIA:
<story acceptance criteria>

RELATED STORIES (for context — do NOT implement these):
<list sibling stories and their statuses so the agent understands the bigger picture>

WORKTREE: ../design-build-<task-slug>
BRANCH: <task-branch> (already checked out in the worktree)

INSTRUCTIONS:
1. Work ONLY in the worktree path above
2. Read CLAUDE.md for project conventions
3. Read the architecture docs in docs/<feature-slug>/ for full design context
4. Plan your approach before coding — this is a complex task
5. Write failing tests FIRST
6. Implement with attention to cross-cutting concerns
7. Run ALL quality gates: tests, linting, type checking
8. Commit your work with descriptive messages referencing <story-id>
9. Push the branch: git push -u origin <task-branch>

Do NOT:
- Create or switch branches
- Modify beads issues
- Create PRs
- Work outside the worktree

IMPLEMENTATION RESULT: SUCCESS
Story: <story-id>
Commits: <list of commit hashes>
Files changed: <list>
Tests added: <count>
Summary: <1-2 sentences>

Or:

IMPLEMENTATION RESULT: FAILURE
Story: <story-id>
Error: <what went wrong>
Details: <explanation>
```

#### Step 3: Handle results and create PRs

For each completed subagent:

**On SUCCESS:**

1. Create a PR targeting the feature branch:
```bash
gh pr create \
  --head <task-branch> \
  --base <feature-branch> \
  --title "<type>(<scope>): <short story title>" \
  --body "$(cat <<'EOF'
## Summary
<1-3 bullet points>

## Story
Implements: `<story-id>` — <story title>
Part of feature: `<feature-id>` — <feature title>

## Changes
<list of changes>

## Test plan
- [x] Unit tests added and passing
- [x] Linting passes
- [x] Type checking passes

Generated with Claude Code
EOF
)"
```

2. Proceed to Phase 4 (Review) for this PR.

**On FAILURE:**
- If a code issue: retry once with error context
- If a dependency or environment issue: log it, skip, and continue with other tasks
- Update the story:
  ```bash
  bd update <story-id> --append-notes "Implementation failed: <error summary>"
  ```

#### Step 4: Clean up completed worktrees

After a task's PR is merged (Phase 4), remove its worktree:

```bash
git worktree remove ../design-build-<task-slug>
git branch -d <task-branch>
```

---

## Phase 4: Review and Merge PRs into Feature Branch

**Every PR must be reviewed before merging.** Do not auto-merge.

### For each PR:

#### 1. Review the diff

```bash
gh pr diff <pr-number>
```

Check:
- **Correctness**: Does the code do what the story requires? Are acceptance criteria met?
- **Tests**: Are there meaningful tests? Do they cover the acceptance criteria?
- **Quality**: Does it follow project conventions? Lint clean? Type safe?
- **Scope**: Does it ONLY change what the story requires? No scope creep?
- **Conflicts**: Does it conflict with other PRs in this wave?

#### 2. Run checks

```bash
gh pr checks <pr-number>
```

Wait for CI to pass. If CI fails, diagnose and fix:
```bash
# Check out the task branch in its worktree
cd ../design-build-<task-slug>
# Fix the issue, commit, push
cd /Users/laurentbenchimol/dev/design-build
```

#### 3. Request changes if needed

If the PR has issues, leave a review comment and spawn a fix agent:

```bash
gh pr review <pr-number> --request-changes --body "<specific feedback>"
```

Then spawn a coder-basic subagent in the task's worktree to address the feedback. Re-review after fixes.

#### 4. Approve and merge

Once the PR passes review:

```bash
gh pr review <pr-number> --approve --body "Meets story acceptance criteria"
gh pr merge <pr-number> --merge --delete-branch
```

#### 5. Update the story

```bash
bd close <story-id> --reason "Implemented and merged into <feature-branch>"
```

#### 6. Update feature branch for next wave

After all PRs in a wave are merged:

```bash
git checkout <feature-branch>
git pull origin <feature-branch>
```

This ensures the next wave's worktrees branch from the latest feature branch state.

---

## Phase 5: Iterate Until Complete

Repeat Phases 3-4 for each wave until all subtasks are closed.

After each wave, check progress:

```bash
bd children <feature-id> --json
# Count: how many closed vs. still open?
```

If any stories failed and couldn't be retried:
1. Assess whether the feature can still be delivered without them
2. If critical, report to the user and stop
3. If non-critical, note it in the final PR description

---

## Phase 6: Final Validation

After all subtasks are implemented and merged into the feature branch:

### 1. Run full quality gates on the feature branch

```bash
git checkout <feature-branch>
git pull origin <feature-branch>

# Backend
cd backend
source .venv/bin/activate
pytest
ruff check app/ tests/
cd ..

# Frontend
cd frontend
npx tsc --noEmit
npm run build
cd ..
```

**All gates MUST pass.** If anything fails, fix it directly on the feature branch, commit, and push.

### 2. Verify acceptance criteria

Read the feature's acceptance criteria and verify each one:

```bash
bd show <feature-id> --json
```

For each acceptance criterion, confirm it is met by the implemented code. If any criterion is NOT met, identify the gap and either:
- Fix it directly on the feature branch (if small)
- Create a new story and implement it (if significant)

### 3. Resolve merge conflicts with main

```bash
git fetch origin main
git merge origin/main
```

If conflicts exist, resolve them. Run quality gates again after resolution.

### 4. Verify demo availability

Check that the demo story was completed and demo materials exist. The demo should be:
- A recorded walkthrough (if the demo story produced one), OR
- Clear step-by-step manual demo instructions

If no demo exists, write manual demo instructions based on the feature's demo definition.

---

## Phase 7: Open PR to Main

### 1. Push the final feature branch

```bash
git push origin <feature-branch>
```

### 2. Create the PR

```bash
gh pr create \
  --base main \
  --head <feature-branch> \
  --title "feat: <feature title>" \
  --body "$(cat <<'EOF'
## Feature
`<feature-id>` — <feature title>

## Summary
<3-5 bullet points covering the entire feature>

## What was built
<organized by area: models, APIs, frontend, infrastructure>

## Acceptance Criteria
<list each criterion and confirm it is met>

## Stories Completed
<list all subtask IDs and titles with status>

## Demo
<link to recorded demo OR step-by-step manual demo instructions>

## Test Coverage
- Backend: <test count and coverage>
- Frontend: <test count and coverage>
- Integration: <test count>

## How to Review
<suggested review order: models → APIs → frontend → tests → integration>

---
Generated with Claude Code
EOF
)"
```

### 3. Update the feature

```bash
bd update <feature-id> --set-labels status-in-pr
```

### 4. Report

```
CODE-FEATURE RESULT: SUCCESS
Feature: <feature-id> — <feature-title>
Branch: <feature-branch>
PR: <pr-url> (targeting main)
Stories completed: <count>/<total>
Status: Ready for human review

The PR is open and awaiting human review. Do NOT merge — a human will review and merge.
```

**Do NOT merge the PR to main. A human will review it.**

---

## Worktree Management Rules

1. **Naming convention**: `../design-build-<task-slug>` (sibling to main checkout)
2. **One worktree per parallel task** — never share worktrees between subagents
3. **Install dependencies** in each worktree before spawning subagents
4. **Remove worktrees** after their PR is merged: `git worktree remove <path>`
5. **Never leave orphan worktrees** — track all active worktrees and clean up on completion or failure
6. **Branch from latest feature branch** — always pull the feature branch before creating a new worktree for the next wave
7. **Maximum parallel worktrees**: 4 (to avoid excessive resource usage and dependency install overhead)

```bash
# List active worktrees
git worktree list

# Clean up after merge
git worktree remove ../design-build-<task-slug>
git branch -d <task-branch>

# Emergency cleanup (if worktree is corrupted)
git worktree remove --force ../design-build-<task-slug>
```

---

## Error Handling

| Phase | Failure Mode | Action |
|-------|-------------|--------|
| 0. Resolve | Feature not found | Search broader, ask user |
| 0. Resolve | No ready features | Tell user to run `/refine-feature` first |
| 1. Setup | Feature branch missing | Create from main, warn user |
| 2. Triage | Circular dependencies | Report to user, stop |
| 3. Implement | Subagent fails | Retry once, then skip and report |
| 3. Implement | Worktree creation fails | Check `git worktree list`, clean up, retry |
| 4. Review | PR has conflicts | Rebase task branch on feature branch, re-push |
| 4. Review | CI fails | Fix in worktree, push, re-check |
| 5. Iterate | Critical story can't complete | Report to user, stop |
| 6. Validate | Quality gates fail | Fix on feature branch |
| 6. Validate | Acceptance criteria not met | Create story, implement, merge |
| 7. PR | Merge conflicts with main | Resolve on feature branch |

## Anti-Patterns

- Merging a PR without reviewing it first
- Running more than 4 parallel worktrees
- Forgetting to install dependencies in worktrees before spawning subagents
- Starting a new wave before all PRs from the current wave are merged
- Leaving orphan worktrees after completion
- Merging the final PR to main — that's the human's job
- Implementing stories out of dependency order
- Parallelizing tasks that touch the same files
