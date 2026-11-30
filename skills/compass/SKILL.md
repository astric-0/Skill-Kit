---
name: compass
description: >-
  Consults and grows the investigation knowledge base (KB) at C:\Notes\kb\
  (global/ + <SHORT>/ per-project folders in one git repo). Orients at the
  start of an issue (match symptom -> playbook, first 3 moves), passively
  captures reusable findings into _inbox/<ISSUE>.md while working, and
  promotes/curates them at close-issue. Invoke when the user says "compass",
  "check the kb", "orient", "what does the kb say", "capture this", "add to kb",
  "record this pattern", "curate kb", "kb inbox", or "mine issue <ID> into kb".
---

# compass

The KB is the map; the user holds the compass. Read it before investigating, feed it after — only with evidence and approval.

## Layout (`C:\Notes\kb\` — single git repo)

```text
C:\Notes\kb\
├── README.md           # Layout & frontmatter rules
├── _log.md             # Promotion/curation audit log
├── global\             # Cross-project patterns (Git, PowerShell, OS, tooling)
└── <SHORT>\            # Project-specific KB (e.g., YTD\)
    ├── INDEX.md        # symptom -> playbook, concept -> map (read first)
    ├── gates.md        # G1..Gn checks before trusting a theory
    ├── traps.md        # Dead ends with "Seen N" counts
    ├── playbooks\      # The how (symptom playbooks & moves)
    ├── maps\           # The what (system maps & recipes)
    └── _inbox\<ISSUE>.md  # Unapproved pending captures
```

**First-run auto-scaffold:** If `C:\Notes\kb\` (or a project's `<SHORT>\`) does not exist yet, create the folder structure with starter `README.md`, `INDEX.md`, `gates.md`, `traps.md`, `_inbox\README.md`, and `_log.md`, and initialize git (`git -C C:\Notes\kb init -b main`) if `.git` is missing.

## Mode 1 — orient ("orient", "check the kb", start of investigation)

1. Identify `<SHORT>` from the issue/repo context (if any). Read `global\INDEX.md`, `global\gates.md`, `global\traps.md` and the corresponding files under `<SHORT>\` (they are short).
2. From the issue's symptom, pick **1–2 playbooks** (say why; say "no match" honestly if none fits — that itself is a capture candidate).
3. Read those playbooks and only the maps they link.
4. Output (≤ 15 lines):
   ```text
   🧭 KB match: <playbook> (why) | alt: <playbook>
   First 3 moves: 1) ...  2) ...  3) ...  (each with recipe/link)
   Gates to watch: G<n> <reason specific to this issue>
   Traps seen before: <trap> (Seen N)
   Discriminating question: <one question that splits the hypothesis space>
   ```
5. The KB **suggests**; the evidence decides.

## Mode 2 — capture (passive; runs during any work)

While investigating, notice moments that pass **both** tests:

| Test | Question |
|---|---|
| Evidence | Is there a `file:line`, command/query + output, or request/response proving it? |
| Portable | Would it help a **different** issue (in `<SHORT>` or `global`)? Else it belongs in the issue's own notes. |

Worth noticing especially: a discriminating check that cracked it · a dead end we fell into · a gate we skipped · a theory (yours **or** the user's) that evidence disproved · a reusable command/query · a playbook step that was missing or wrong.

**Disproved theories:** capture only **after the evidence settles it**, not at the moment of disagreement. Word it neutrally as a trap: *"Theory X looked right because Y; disproved by Z"*.

How:
1. Append to `<scope>\_inbox\<ISSUE-ID>.md` (`<scope>` = `<SHORT>` or `global`; create the file if missing). Status: `pending`. No credentials or personal/customer data — placeholders only.
2. **Don't interrupt.** Raise inline only if strong (cracked the bug, or a trap now `Seen >= 2`), as one line at the end of a reply:
   `📌 KB candidate: <claim> -> <target>. Keep? (y/n/edit)`
3. If the user says "capture this" / "add to kb" → write the candidate immediately and show it.
4. If a KB note turned out **wrong or stale** during work, capture a correction candidate against that note (never edit silently).

## Mode 3 — promote (at `close-issue`, or "kb inbox")

1. Read pending `_inbox\<ISSUE-ID>.md` files under `<SHORT>\_inbox\` and `global\_inbox\` (or all pending files if asked).
2. Present candidates as a table: `# · scope · kind · claim · target · evidence`. Ask the user which to promote.
3. For each approved candidate:
   - **Merge before add:** extend an existing note if it covers ≥ 70%; increment `Seen` / append `seen-in`; update `last-verified`.
   - New note only if nothing fits → include frontmatter (`title`, `confidence: verified | inferred`, `seen-in: [...]`, `last-verified: YYYY-MM-DD`); one idea per note; name = the question it answers.
   - Mark `confidence: verified` only with observed evidence; else `inferred`.
4. Mark candidates `approved` / `rejected (<reason>)` in the inbox file (keep the file as the audit trail).
5. Update `<scope>\INDEX.md` if a playbook/map was added; append a row to `C:\Notes\kb\_log.md`.
6. Show the diff, then commit:
   ```powershell
   git -C "C:\Notes\kb" add -A
   git -C "C:\Notes\kb" --no-pager diff --cached --stat
   ```
   Ask before committing (`git -C "C:\Notes\kb" commit -q -m "<ISSUE-ID>: <summary>"`).

## Mode 4 — curate ("curate kb", monthly-ish)

1. Find stale notes (`last-verified` > 6 months) and `inferred` notes with `>= 2` `seen-in` → propose verify/upgrade.
2. Find traps with `Seen >= 3` → propose promoting to a gate or playbook step.
3. Find duplicates/overlaps → propose merges. Find orphans (not linked from `INDEX.md` or any playbook).
4. Check relative markdown links across `C:\Notes\kb\`:
   ```powershell
   $k = "C:\Notes\kb"; Get-ChildItem $k -Recurse -Include *.md | ForEach-Object { $f = $_; [regex]::Matches((Get-Content $f.FullName -Raw), '\]\(([^)#]+)') | ForEach-Object { $l = $_.Groups[1].Value; if ($l -notmatch '^http' -and -not (Test-Path (Join-Path $f.DirectoryName $l))) { "BROKEN: $($f.FullName) -> $l" } } }
   ```
5. Present all proposals as one table; apply only approved ones; log + commit.
6. **Removals:** never delete files — give the user the `git rm` / `Remove-Item` command.

## Mode 5 — backfill ("mine issue <ID> into kb")

For an already-closed issue: read its folder in `C:\Notes\Projects\<SHORT>\Issues\` (and accessible session transcripts if supported by the current tool), extract candidates with the two tests, write them to `<scope>\_inbox\<ISSUE-ID>.md`, then run **promote**.

## Report Style

- Lead with the match or the candidate, not the process.
- Tables over prose; `✅ verified · ⚠️ inferred · ❓ unverified` on every claim drawn from the KB.
- Always cite the KB note path (e.g., `YTD\playbooks\x.md`) so the user can open it.

## Rules

- The KB is advice, not truth: a KB claim still needs this issue's evidence. Say when relying on an `inferred` note.
- Write only inside `C:\Notes\kb\`. Never edit existing KB notes without approval (inbox → promote). Inbox writes are allowed.
- Never delete or overwrite KB files; never run destructive git (`reset --hard`, `clean`, force push). Give the user the command.
- No credentials, connection strings with passwords, customer names, or private identifiers in promoted notes — use placeholders.
- Keep notes short and tabular; if a note exceeds ~60 lines, split it.
- Disagree when the KB and the evidence conflict — and capture the correction.
