---
name: add-issue
description: >-
  Collaboratively discusses, scopes, and recommends new GitHub issues (or
  sequenced issue roadmaps) before drafting them, and never pushes or creates
  issues on GitHub without explicit user confirmation. Use when the user wants
  to plan, brainstorm, or add new issues for a project.
---

# add-issue

Helps plan and refine well-scoped GitHub issues through discussion and concrete
recommendations, keeping creation gated behind explicit user approval.

## Prerequisites

- `gh` CLI authenticated (for reading existing issues and creating approved ones)
- Target GitHub repo (`<owner>/<repo>`) from user input, current git remote, or repo `work\meta.md`

## Procedure

### 1. Gather Project Context

- Identify the target repo (`<owner>/<repo>`).
- Check existing open issues to avoid duplicates and align sequencing:
  ```powershell
  gh issue list --repo <owner/repo> --state open --limit 30
  ```

### 2. Discuss & Recommend

- **Ask clarifying questions** when requirements, UX, or edge cases are ambiguous.
- **Make concrete recommendations** as a senior dev:
  - Suggest splitting large features into small, testable, well-sequenced issues.
  - Recommend implementation order, package boundaries, and any dependencies between issues.
  - Flag potential tradeoffs or simpler alternatives.
- Iterate with the user until the scope and sequence are agreed upon.

### 3. Draft & Preview (Do Not Create Yet)

Present the proposed issue(s) in a clear preview:
- **Title** (concise, scoped)
- **Goal & Scope** (bulleted deliverables / acceptance criteria)
- **Sequence / Dependencies** (if creating multiple issues)
- **Labels** (if applicable)

**HARD RULE:** Do **NOT** run `gh issue create` or push anything to GitHub until the user explicitly confirms (e.g., "create them", "push it", "yes, add on GitHub").

### 4. Create Approved Issue(s)

Once the user explicitly approves:

```powershell
gh issue create --repo <owner/repo> --title "<title>" --body "<body>"
```

*(Add `--label "<label>"` only if labels exist/are requested.)*

### 5. Verify

- Confirm all created issue numbers and URLs from the `gh issue create` output.
- Report the final list to the user.
