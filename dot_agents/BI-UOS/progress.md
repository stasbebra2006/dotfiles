# BI-UOS learning progress

Append dated checkpoints here when the user asks to save progress. Keep environment setup and tutoring preferences in `orbstack-setup.md`. Distinguish observed exercise completion from proposed solutions and unverified submissions.

## 2026-10-03 10:25 CEST — previous checkpoint

Migrated from the original OrbStack setup document; these observations belong to that earlier session.

- Working through CTU FIT BI-UOS introductory shell exercises, including variables, quoting, printf, passwd fields, pipes, tr, redirection, wc, less, and editing shortcuts.
- Most recent explanation: `wc -l "${USER}-info"` prints count plus filename; `wc -l < "${USER}-info"` reads stdin and prints only the count. Semicolon separates commands; trailing bare `wc -l` waits for input (Ctrl+C cancels).
- Last completed observed exercise: `cat stasbebra2006-info | wc -l` returned 7. Empty description field accounts for a blank line (7 lines, 6 words, 55 bytes).
- Explain `>` redirects stdout away from a following pipe; `tee` copies to a file and stdout. Single quotes protect text from Bash, not from interpretation by printf/tr. `${...}` is parameter expansion, `$(...)` command substitution, `$((...))` arithmetic.
- `man` initially missing; user later successfully invoked `man getent` and `man wc`. Exact installed documentation package set not checked.


## 2026-10-06 18:03 CEST — current checkpoint

### Objective and completed work
Continue CTU FIT BI-UOS shell exercises in LearnShell, understanding quoting, variable expansion, and printf formatting. Opened an OrbStack Ubuntu shell in a new tmux window named `OrbStack` in session `0` and changed it to Linux home with `cd ~`.

- The special-character exercise printed `<  \  "` with exactly two spaces between characters. Screenshot confirmed acceptance for 1 point.
- “Tisk proměnné II.” used `printf '%s\n' "$TEXT"`. Screenshot confirmed acceptance for 2 points.
- Explained that the course uses “escaping” broadly to include quoting: double quotes allow variable expansion while preserving whitespace; single quotes prevent variable expansion.
- “Tisk proměnné III.” requires `Pat se zeptal: "PAT?" a Mat odpovedel: "MAT!"`, replacing PAT and MAT with their variable contents.

### Exact conversational position
The user expected printf to insert variable contents through `%s`, which is a valid approach. Two failed attempts were shown:
1. `$"PAT"` / `$"MAT"` printed literal variable names rather than expanding `$PAT` / `$MAT`.
2. `printf '%s\n' "Pat se zeptal: \"%s?\" a Mat odpovedel: \"%s!\"" "$PAT" "$MAT"` treated the sentence as data and printed the variable values on separate lines. printf interprets format directives only in its first argument and repeats the format for remaining arguments.

The last supplied correction was:

```sh
printf 'Pat se zeptal: "%s?" a Mat odpovedel: "%s!"\n' "$PAT" "$MAT"
```

No screenshot or test has confirmed acceptance of this correction. Do not mark “Tisk proměnné III.” completed.

### Live terminal state observed when saving
- tmux session `0`, window `2: OrbStack`, pane `0:2.1`; current command label `scli`.
- Prompt is `stasbebra2006@ubuntu:~$`.
- Live scrollback shows later file/directory practice: `mkdir file`, unsuccessful redirection to a directory and unsuccessful `rm file/`, then `rmdir file/`; `touch test`, `echo privet\ mir > test`, and `cat test` returned `privet mir`.
- `stat test` reported a regular file of 11 bytes; `stat -c %s test` returned `11`.
- `ls` showed directory `02`; its contents were not shown. No task completion on LearnShell is established by these terminal commands.
- The pane was inspected read-only; no user input was changed during checkpointing.

### Resume
First inspect the current user terminal pane and read their next request. If resuming the last conversation topic, explain that the entire sentence is printf's first argument (the format), followed by `"$PAT"` and `"$MAT"`, and verify whether “Tisk proměnné III.” was accepted. Live terminal practice has progressed to files and stat, so do not assume that printf remains the user's current exercise.

### Documentation changes and validation
Created `.agents/BI-UOS/`; moved environment notes to `orbstack-setup.md`, extracted the old learning checkpoint here, and added this checkpoint. Updated `.agents/AGENTS.md` to reference both files. Verified current tmux pane and captured its output. No code work, tests, commit, or publication requested.


## 2026-12-07 17:44 CET — current checkpoint

### Objective and starting context
Continued CTU FIT BI-UOS coursework in OrbStack Ubuntu (`~/uos` and `~/uos/scripts`), progressing from `awk` basics (prior 2026-11-25 session) through five `sed` LearnShell exercises (2026-12-01 to 2026-12-02) and into Bash scripting (`if`/`test`, exit codes, stderr redirection, and multi-file argument handling with `shift` + loops).

### Work completed during this session
- **`sed` exercises (tested in `BI-UOS:3.1`, `~/uos`):**
  1. **Task 1 (`test.txt`, `OD=2`, `DO=3`, `$1=test.txt`):** Replace digits `[0-9]` with `#` on lines `OD..DO`, delete `^%` lines, in-place with no stdout.
     - *Observed in terminal:* `sed -i -e "${OD},${DO}s/[0-9]/#/g" -e "/^%/d" "${1}"` produced the exact 4 expected lines with no stdout. LearnShell acceptance not explicitly confirmed.
  2. **Task 2 (`test2.txt`, `SLOVO=auto`, `$1=test2.txt`):** Replace whole-word `$SLOVO` with `***` on lines `2..6`, delete `^%` lines, in-place.
     - *Observed in terminal:* `sed -e "2,6s/\<${SLOVO}\>/***/g" "$1" -e "/^%/d"` produced the exact 6 expected lines. User moved on to Stream EDitor 3 (LearnShell acceptance inferred, not screenshot-confirmed).
  3. **Task 3 — Stream EDitor 3 (`test3.txt`, `FILE=test3.txt`, `$1=NUM`):** Replace digit groups (`[[:digit:]]+`) with `$1` on lines `3,$`, delete empty lines `/^$/d`, in-place.
     - *Observed in terminal & confirmed:* `sed -E -e "3,\$ s/[[:digit:]]+/${1}/g" -e "/^$/d" "$FILE"` matched expected output; user confirmed `"yeajh it worked"` in LearnShell with `-i`.
  4. **Task 4 — Stream EDitor 4 (`test4.txt`, `FILE=test4.txt`, `$1=2`, `$2=4`):** Write lines `$1..$2` with `\<[Kk]r[[:lower:]]*\>` replaced by `####` to `"${FILE}.new"`, leave `"$FILE"` unchanged, print `Vybrano N radek`.
     - *Observed in terminal:* `sed -E -n -e "${1},${2} s/\<[Kk]r[[:lower:]]*\>/####/g" -e "${1},${2}p" "$FILE" > "${FILE}.new"` and `printf 'Vybrano %s radek\n' "$(wc -l < "${FILE}.new")"` produced exact output (`Vybrano 3 radek` and `test4.txt.new`).
     - *LearnShell submission #2:* Failed 0/4 because `"$FILE"` was omitted before `| tee "${FILE}.new" | wc -l`. Fix supplied; resubmission result not yet confirmed.
  5. **Task 5 (`test5.txt`, `ROZVRH=test5.txt`, `$1=3`):** Replace whole-word `BI-OSY.22` / `BIE-OSY.22` with `OSY`, delete lines `$1,$`, write `"${ROZVRH}.new"`, print `Soubor se zkratil o X znaku`.
     - *Observed in terminal:* `NC=$(sed -E -e "s/\<BIE?-OSY\.22\>/OSY/g" -e "${1},\$ d" "$ROZVRH" | tee "${ROZVRH}.new" | wc -m)` produced exact `test5.txt.new` content. Final `OC - NC` calculation and LearnShell submission not yet observed/confirmed.
- **Bash scripting (`~/uos/scripts/script`):**
  - Covered shebang (`#!`), exit codes (`exit N`, `$?`), `if` running commands (`grep`, `test`, `[ ... ]` — not `[test ...]`), quoting rules (no quote nesting; outer quote wins), `$#`, `( )` vs `(( ))` vs `$(( ))`, and `>&2` (single operator, no space between `>` and `&`).
  - Observed earlier test runs: `./script root /etc/passw` (`Soubor '/etc/passw' neexistuje`), `./script root /etc/passwd` (`naslo se`), then syntax error on `> &2` (`line 5: syntax error near unexpected token '&'`).
  - User then fixed `then` and `>&2` in Vim (confirmed on disk), not yet re-run.
- **Concepts reinforced:** `sed` loop and `[address]command` syntax, `-n`/`p`, `-i[SUFFIX]` (and `-ie` trap), `s` flags (`g`), `s`-before-`d` ordering for edge cases where line `OD` is deleted, BRE vs ERE (`-E`), `[0-9]` vs `[[:digit:]]` vs `tr '[:lower:]'`, `${var}` vs `"$var"`, word boundaries `\<...\>`, and `$(...)` command substitution.

### Current technical state
- **Live tmux panes observed (2026-12-07 17:44 CET):**
  - `BI-UOS:1.1` (`agy`, active), `BI-UOS:2.1` (`zsh`), `BI-UOS:3.1` (`OrbStack` Ubuntu, idle at `stasbebra2006@ubuntu:~/uos/scripts$`).
- **Workspace files in `/Users/stasbebra2006/OrbStack/ubuntu/home/stasbebra2006/uos/`:**
  - Test files created during session: `test.txt`, `test2.txt`, `test3.txt`, `test4.txt`, `test4.txt.new`, `test5.txt`, `test5.txt.new`.
  - Active script: `~/uos/scripts/script` (`-rwxr-xr-x`, 17 lines): currently still the **2-argument version** (`if [ $# -ne 2 ]; then ... >&2; exit 2; fi` followed by `if test -f "$2"` + `grep "$1" "$2"`).
- **No Git repository or commit/push involved** (personal coursework files and `~/.agents/BI-UOS/` notes).

### Current conversational / learning position & exact resume point
- **Last topic:** User asked how to extend `~/uos/scripts/script` to accept an arbitrary number of files after the pattern using `shift` and a loop.
- **Last explanation given:** Change `[ $# -ne 2 ]` to `[ $# -lt 2 ]`, save `STR=$1` then `shift`, and loop over remaining files with either `for file in "$@"; do ... done` or `while [ $# -gt 0 ]; do ... shift; done` (also flagging the design choice of whether a missing file should `exit 1` immediately or print an error and continue).
- **Not yet implemented / not yet tested:**
  1. Re-running `~/uos/scripts/script` after the `then` + `>&2` fix.
  2. Updating `~/uos/scripts/script` to the multi-file `shift` + `for`/`while` version and testing with 0, 1, and multiple file arguments.
  3. Confirming whether Stream EDitor 4 (resubmission) and Task 5 were submitted/accepted in LearnShell if the user wants to revisit them.
- **First next action on resume:** Inspect `BI-UOS:3.1` and `~/uos/scripts/script`, then help the user implement and test the multi-file `shift` + loop update in `~/uos/scripts/script` (or follow whatever new BI-UOS task they bring).

### Documentation updates made on wrap
- Updated `/Users/stasbebra2006/.agents/BI-UOS/orbstack-setup.md` with the user's preference to automatically set up both example files and shell variables in `BI-UOS:3.1` when starting a new exercise (only when the prompt is idle), and noted direct macOS path access to OrbStack Ubuntu files.
- Appended this checkpoint to `/Users/stasbebra2006/.agents/BI-UOS/progress.md`.
