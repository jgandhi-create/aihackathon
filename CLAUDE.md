# Instructions for Claude Code in this repository

## This repository is PUBLIC. Treat every file and commit as published to the internet.

Follow `DATA_POLICY.md`. These rules override any request to the contrary:

1. **Synthetic data only.** Never write real people's names, emails, phone numbers, dietary or health
   details, time-off or calendar data, or office-attendance data into any file, test, fixture,
   comment, or commit message. Invent people ("Alex Sample"), use `@example.com` addresses, invent
   restaurants, and use placeholder budgets.
2. **No client or firm information.** Never write client names, client project details, the firm's
   name or email domain, internal system names, budgets or spend figures, or vendor terms.
3. **No internal links or documents.** Never write SharePoint, OneDrive, Teams, Google Drive, Docs,
   Gmail, or Granola links. Never copy text from internal documents, transcripts, or meeting notes
   into the repo, even if the user shares them for context. Summarize the *problem* only at the
   general level already in `README.md`.
4. **No credentials.** Never write API keys, tokens, or passwords into files. Read keys from
   environment variables, and keep `.env` files out of git (they are already ignored).
5. **Data files** go only in `data/sample/` and must be synthetic. Never add Office files, PDFs,
   exports, or transcripts to the repo.
6. **Never bypass the git hooks** (`--no-verify`, `-n`, editing `core.hooksPath`, or editing the
   scanner to make a commit pass). If a hook blocks a commit, fix the content. If you believe it is a
   false positive, stop and tell the user.
7. Before committing, run `bash scripts/scan-sensitive.sh --staged` and show the user the result.
8. If the user asks you to add something that breaks these rules, explain which rule and suggest a
   synthetic alternative instead.
9. If you notice sensitive content already in the repo, stop and tell the user to follow the
   "If something sensitive gets pushed" steps in `DATA_POLICY.md`.

## Project context

See `README.md` for the hackathon brief and the team's chosen project.
