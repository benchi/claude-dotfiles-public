---
name: refine-feature
description: Refine a draft feature into an implementation-ready plan — architect components, decompose into subtasks, and validate completeness. Human-only, invoked as /refine-feature <feature-name-or-id>.
user_invocable: true
---

# Refine Feature

Take a `status-draft` feature and produce a complete, architect-validated implementation plan: architecture documents committed to the feature branch, every piece of work captured as beads stories, and the whole set labeled `status-ready`.

**Input:** `$ARGUMENTS` is a feature name (text search) or beads ID. If empty, list draft features for the user to choose.

---

## Phase 0: Resolve the Feature

### If `$ARGUMENTS` is empty

List all draft features and ask the user to pick one:

```bash
bd list --label status-draft --type feature --json
```

Present the list and wait for the user to choose. Do not proceed until a feature is selected.

### If `$ARGUMENTS` looks like a beads ID (e.g., `design-build-xyz`)

```bash
bd show $ARGUMENTS --json
```

Verify it exists and is a feature. If not found, search by name instead.

### If `$ARGUMENTS` is a name/description

```bash
bd search "$ARGUMENTS" --label status-draft --type feature --json
```

If exactly one match, use it. If multiple, present them and ask the user to choose. If none, search without the `status-draft` filter and report what was found.

### Store the resolved feature

After resolution, fetch the full feature:

```bash
bd show <feature-id> --json
```

Record: `FEATURE_ID`, `FEATURE_TITLE`, feature description, acceptance criteria, design notes, and any existing children.

---

## Phase 1: Verify Feature Requirements

Ensure the feature has a clear description and echo it back to the user. If the description is not clear, interview the
user to clarify the requirements.

Ensure the feature has a clear set of success criteria. These success criteria will be used to test and validate the
feature. Both the user and Claude need to be aligned on the definition. If the success criteria are not clear, interview
the user for more details. Echo the success criteria back to the user when complete.

Ensure the feature has a clear demonstration (demo) that will be shown when the feature is complete. If the demo is not
clearly specified, interview the user to get clear requirements for the demo. Echo the demo back to the user when ready.

Ask the user whether there are any major architectural constraints they would like to impose on the feature.

Any changes that are discussed with the user should be updated in the beads feature using bd. 

Once all requirements, success criteria, and architectural constraints are clear and persisted with bd, move to Phase 2.

---

## Phase 2: Architectural Analysis

### 1. Check out the feature branch

The feature branch was created by `/define-feature`. Find and check it out:

```bash
git fetch origin
git branch -r | grep -i "feature/"
```

Match the branch to the feature name. Check it out:

```bash
git checkout <feature-branch>
git pull origin <feature-branch> 2>/dev/null || true
```

If no matching branch exists, create one:

```bash
git fetch origin main
git checkout -b feature/<slugified-feature-name> origin/main
```

### 2. Spawn coder-advanced for architectural analysis

Use the Agent tool with `subagent_type: "coder-advanced"`:

```
You are performing architectural analysis for a feature. Do NOT implement anything — produce architecture documents only.

FEATURE: <feature-id>
TITLE: <feature-title>
DESCRIPTION:
<full feature description>

ACCEPTANCE CRITERIA:
<acceptance criteria>

DESIGN NOTES:
<design field content>

BRANCH: <feature-branch> (already checked out)
PROJECT ROOT: <cwd>

YOUR TASKS:

1. **Read CLAUDE.md and ARCHITECTURE.md** to understand the project stack, conventions, and existing architecture.

2. **Deep-explore the codebase** to understand:
   - Existing data models and their relationships
   - Existing API routes and patterns
   - Frontend component structure and state management patterns
   - Testing patterns and infrastructure
   - Any code that this feature will touch or extend

3. **Analyze the feature requirements** against the codebase:
   - What new components/modules are needed?
   - What existing components need modification?
   - What are the data flow implications?
   - What are the security/auth implications?
   - What are the performance considerations?

4. **Produce architecture documents** and commit them to the feature branch:

   Create `docs/<feature-slug>/` directory with:

   a. `architecture.md` — System design for this feature:
      - Component overview (Mermaid diagram)
      - Data flow for key operations (Mermaid sequence diagrams)
      - Integration points with existing system
      - Security considerations
      - Performance considerations

   b. `data-models.md` — Data model design:
      - New models/tables with field definitions and types
      - Relationships to existing models (Mermaid ER diagram)
      - Migration strategy (additive only)
      - Separation of concerns rationale

   c. `api-design.md` — API design:
      - New/modified endpoints with method, path, request/response schemas
      - Auth/permission requirements per endpoint
      - Error responses and status codes
      - Pagination/filtering if applicable

   d. `implementation-plan.md` — Ordered implementation steps:
      - Numbered list of discrete work items
      - Dependencies between items (what blocks what)
      - For each item: scope, files affected, estimated complexity (S/M/L)
      - Items must cover: data models, APIs, frontend, integration tests, demo

5. **Commit the architecture documents:**
   ```bash
   git add docs/<feature-slug>/
   git commit -m "docs: architecture for <feature-title>"
   git push -u origin <feature-branch>
   ```

6. **Report your analysis** in this format:

   ARCHITECTURE RESULT: SUCCESS
   Feature: <feature-id>
   Branch: <feature-branch>
   Documents: <list of files created>
   New models: <list of new data models identified>
   New APIs: <list of new endpoints identified>
   Work items: <count of discrete implementation items>
   Key risks: <any risks or open questions>
   Summary: <2-3 sentence overview>

   Or on failure:

   ARCHITECTURE RESULT: FAILURE
   Feature: <feature-id>
   Error: <what went wrong>
   Details: <explanation>
```

### 3. Handle the result

**On SUCCESS:** Read back the committed architecture documents for use in Phase 2.

**On FAILURE:** Report to the user and stop.

---

## Phase 3: Create Beads Stories

Using the architecture documents from Phase 2, create beads stories for every piece of implementation work. Stories must be exhaustive — every line of the feature's acceptance criteria must be traceable to at least one story.

### Story Categories

Create stories in this order (later categories may depend on earlier ones):

#### A. Data Model Stories

For each new or modified data model identified in `data-models.md`:

```bash
bd create \
  --title "Model: <ModelName> — <brief description>" \
  --type task \
  --parent <feature-id> \
  --priority 2 \
  --description "<what this model represents, fields, relationships, constraints>" \
  --acceptance "<specific testable criteria: model exists, fields validated, relationships work, migration runs cleanly>" \
  --set-labels status-draft \
  --json
```

Include in description:
- Exact fields with types
- Relationships (FK, M2M, etc.)
- Constraints and validations
- Migration notes (additive only)
- Separation of concerns: what this model IS and IS NOT responsible for

#### B. API Stories

For each new or modified API endpoint identified in `api-design.md`:

```bash
bd create \
  --title "API: <METHOD /path> — <brief description>" \
  --type task \
  --parent <feature-id> \
  --priority 2 \
  --description "<endpoint details: method, path, auth, request/response schema, error cases>" \
  --acceptance "<specific criteria: endpoint responds correctly, auth enforced, validation works, errors return proper codes>" \
  --set-labels status-draft \
  --json
```

#### C. Frontend Stories

For each new or modified frontend component/page:

```bash
bd create \
  --title "UI: <ComponentName> — <brief description>" \
  --type task \
  --parent <feature-id> \
  --priority 2 \
  --description "<component purpose, user interaction, state management, API integration>" \
  --acceptance "<specific criteria: renders correctly, handles loading/error states, responsive, accessible>" \
  --set-labels status-draft \
  --json
```

#### D. Integration & Cross-Cutting Stories

For work that spans multiple layers:

- **Integration testing story**: End-to-end tests covering the full feature flow
- **Demo creation story**: Steps to demonstrate the feature per the demo definition in the parent feature
- **Documentation story** (if needed): User-facing docs, API docs, etc.

```bash
bd create \
  --title "Integration: <description>" \
  --type task \
  --parent <feature-id> \
  --priority 2 \
  --description "<what this covers, which components it ties together>" \
  --acceptance "<specific criteria>" \
  --set-labels status-draft \
  --json
```

### Setting Dependencies — EXHAUSTIVE

**Every dependency between stories MUST be captured in beads.** This is critical for implementation prioritization — `bd ready` uses the dependency graph to surface unblocked work.

After all stories are created, systematically analyze and record dependencies:

#### Step 1: Build the dependency matrix

For each story, ask: _"What other stories must be completed before this one can start?"_

Common dependency patterns:
- **Data model → API**: An API endpoint cannot be built until its underlying model exists
- **API → Frontend**: A UI component cannot integrate until its API is available
- **Shared utility → Consumers**: If multiple stories need a shared helper, type, or config, create a story for it and make the others depend on it
- **Migration → Everything else**: Schema migrations must run before any code that uses new columns/tables
- **Auth/permissions → Protected routes**: Permission logic must exist before routes that enforce it
- **Integration tests → All components they test**: Integration tests depend on every component in the flow
- **Demo → Integration tests**: Demo depends on integration passing

#### Step 2: Identify cross-story data dependencies

Look for less obvious dependencies:
- Story A creates a type/interface that Story B imports
- Story A adds a config value that Story B reads
- Story A modifies a shared module that Story B also touches (serialize these to avoid conflicts)
- Story A creates test fixtures or factories that Story B's tests need

#### Step 3: Record all dependencies

```bash
bd dep add <blocked-story> <blocker-story>
```

For every dependency identified. Do not skip any — a missing dependency means `bd ready` will surface a story before its prerequisites are done, leading to implementation failures.

#### Step 4: Validate the dependency graph

```bash
bd graph <feature-id>
```

Verify:
- The graph is acyclic (no circular dependencies)
- There is a clear starting point (stories with no blockers — these are what `bd ready` will show first)
- The critical path is logical (the longest chain of dependencies makes sense)
- No story is an island unless it is truly independent of all others

### Completeness Check

Before proceeding, verify both **coverage** and **dependency completeness**:

1. Read the parent feature's acceptance criteria
2. For each criterion, identify which story (or stories) will satisfy it
3. If any criterion is not covered, create an additional story
4. For each newly created story, analyze its dependencies and add them

```bash
# Verify all stories and their dependency counts
bd children <feature-id> --json
```

Every story should have either:
- At least one dependency (it depends on something), OR
- At least one dependent (something depends on it), OR
- A documented reason why it is fully independent (e.g., "standalone config change")

---

## Phase 4: Validation by pm-architect

### 1. Spawn pm-architect for review

Use the Agent tool with `subagent_type: "pm-architect"`:

```
You are reviewing a refined feature plan for completeness and correctness.

FEATURE: <feature-id>
TITLE: <feature-title>

FEATURE DESCRIPTION:
<full feature description and acceptance criteria>

ARCHITECTURE DOCUMENTS:
<path to docs/<feature-slug>/ on the feature branch>

Read the feature, all of its subtasks, and the architecture documents. Then evaluate:

STEP 1: Read everything
  bd show <feature-id> --json
  bd children <feature-id> --json
  Read each child story in full: bd show <child-id> --json
  Read the architecture docs in docs/<feature-slug>/

STEP 2: Evaluate completeness
  For EACH acceptance criterion in the parent feature:
  - Which subtask(s) will satisfy it?
  - If none, this is a GAP

  For EACH subtask:
  - Is the description specific enough to implement without guessing?
  - Are acceptance criteria testable?
  - Are dependencies correct?

STEP 3: Evaluate architectural soundness
  - Do the data models follow OOP design principles and separation of concerns?
  - Are API designs consistent with existing project patterns?
  - Are there missing stories (migrations, config, shared utilities, error handling)?
  - Will the demo story actually demonstrate all acceptance criteria?

STEP 4: Evaluate dependency completeness (CRITICAL)
  Run: bd graph <feature-id>
  - Is the dependency graph acyclic?
  - For each story, are ALL of its prerequisites captured as dependencies?
  - Are there stories that share/modify the same files but lack a dependency between them? (conflict risk)
  - Are there cross-story data dependencies (shared types, config, fixtures) missing?
  - Does `bd ready` (filtered to this feature's children) surface the correct starting stories?
  - Is every story either a dependency or a dependent of at least one other story, unless truly independent?

STEP 4: Report

REVIEW RESULT: APPROVED
Feature: <feature-id>
Stories reviewed: <count>
Dependencies verified: <count> dependencies across <count> stories
Coverage: All acceptance criteria mapped to subtasks
Notes: <observations, or "None">

Or:

REVIEW RESULT: CHANGES NEEDED
Feature: <feature-id>
Stories reviewed: <count>
Gaps:
1. <acceptance criterion X is not covered by any subtask>
2. <story Y has vague acceptance criteria: "it should work" — needs specifics>
Missing stories:
- <description of story that should be added>
Dependency issues:
- <story A should depend on story B because...>
- <stories C and D both modify file X but have no ordering dependency — conflict risk>
- <story E has no dependencies and no dependents — is it truly independent?>
Architecture concerns:
- <specific concern>
```

### 2. Handle review result

**If APPROVED:** Proceed to Phase 5.

**If CHANGES NEEDED:**

For each gap or issue identified:
1. Create missing stories with `bd create --parent <feature-id>`
2. Update vague stories with `bd update <id> --description "..." --acceptance "..."`
3. Fix dependencies with `bd dep add`
4. Re-run the pm-architect review

Repeat until the reviewer approves. Maximum 3 iterations — if still not approved after 3 rounds, present the remaining issues to the user for guidance.

---

## Phase 5: Mark Ready

Once the pm-architect approves:

### 1. Label the feature as ready

```bash
bd update <feature-id> --set-labels status-ready
```

### 2. Label all subtasks as ready

```bash
bd children <feature-id> --json
```

For each child:
```bash
bd update <child-id> --set-labels status-ready
```

### 3. Report success

```
Feature refined and ready for implementation:

  Feature:    <feature-id> — <feature-title>
  Branch:     <feature-branch>
  Subtasks:   <count> stories created
  Status:     All labeled status-ready

  Architecture docs committed to branch:
  - docs/<feature-slug>/architecture.md
  - docs/<feature-slug>/data-models.md
  - docs/<feature-slug>/api-design.md
  - docs/<feature-slug>/implementation-plan.md

  Next steps:
  - Implement individual stories: /code-task <story-id>
  - Or implement the whole feature: /work <feature-id>
```

---

## Error Handling

| Phase           | Failure Mode                                                     | Action                                   |
|-----------------|------------------------------------------------------------------|------------------------------------------|
| 0. Resolve      | Feature not found                                                | Search broader, ask user                 |
| 0. Resolve      | No draft features exist                                          | Tell user to run `/define-feature` first |
| 1. Verify       | Feature does not contain clear requirements and success criteria | Interview user until it is clear         |
| 2. Architecture | coder-advanced fails                                             | Report error, stop                       |
| 2. Architecture | No feature branch exists                                         | Create one off main                      |
| 3. Stories      | bd create fails                                                  | Retry once, then report                  |
| 4. Validation   | pm-architect finds gaps                                          | Fix and re-review (max 3 rounds)         |
| 4. Validation   | Still not approved after 3 rounds                                | Escalate to user                         |

## Anti-Patterns

- Creating stories without reading the architecture documents first
- Writing vague acceptance criteria ("it should work", "handle errors")
- Skipping the pm-architect review — completeness validation is mandatory
- Labeling stories `status-ready` before pm-architect approval
- Implementing any code — this skill produces plans, not code
- Creating stories that duplicate existing ones — always check `bd children` first
