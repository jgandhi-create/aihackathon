# Data Policy for This Public Repository

**Read this before your first commit.** This repository is public. Every file, every commit message,
and every past version of every file can be read, copied, and cached by anyone, permanently.
Deleting something in a later commit does **not** remove it.

## The one rule

> **If it came from a client, a colleague, or an internal system, it does not go here.**
> **Use made-up data instead.**

When in doubt, leave it out and ask the repo owner.

## Never commit

| Category | Examples (all of these are blocked) |
|---|---|
| **Client information** | Client names, code names, project names, logos, deal or engagement details, anything from a client deliverable, or a description specific enough to identify a client ("a Midwest regional insurer we worked with last spring") |
| **Real people's names and contact details** | Any real person: colleagues, the lunch coordinator, clients, experts, recruits. Includes first names, initials-plus-context, email addresses, phone numbers, and chat handles |
| **Personal information about real people** | Dietary restrictions, allergies, health or religious needs, time off, calendar entries, office attendance, staffing assignments, food preferences tied to a person |
| **Internal firm documents** | Kickoff decks, interview transcripts, meeting notes, AI meeting summaries, spreadsheets, screenshots of internal tools, anything marked confidential, and **links** to SharePoint, OneDrive, Teams, Google Drive or Docs, Gmail, or Granola |
| **Internal firm knowledge** | Budgets and actual spend, vendor relationships and terms, rates, headcount, internal system names, the firm's email domain, and internal process details beyond the general level in the README |
| **Credentials** | API keys (including Claude API keys), passwords, tokens, `.env` files, private keys, login details for any service |
| **Raw exports** | Anything exported from a catering platform, calendar, HR or staffing system, email, or chat, even "just for testing" |

## Fine to commit

- Code, configuration, and documentation you wrote
- **Synthetic data:** invented people (for example "Alex Sample", "Jordan Test"), `@example.com`
  email addresses, invented restaurants, and placeholder budgets. Put sample files in `data/sample/`
- General descriptions of the problem at the level of detail already in the README
- Links to public documentation (Anthropic docs, library docs, and similar)
- Screenshots of **our own tool running on synthetic data**, saved in `docs/images/`

## Tricky cases

- **"Anonymized" is not enough** if a colleague could still guess who or what it is. "The vegetarian
  on the healthcare team" identifies a person. Replace the details, not just the name.
- **Giving Claude context.** It is fine to show Claude an internal document so it understands the
  problem, but keep that file **outside this repo folder** (for example, in your Downloads folder),
  and never ask Claude to copy its contents into the repo.
- **Commit messages and branch names are public too.** Keep them about the code.
- **Your commit email is public.** Use your GitHub `noreply` address (see README, step 2). The hooks
  will stop you if you don't.
- **Claude Code memory and local settings** (`CLAUDE.local.md`, `.claude/settings.local.json`) are
  git-ignored. Keep it that way.

## The automated guards

These are a safety net, not a substitute for judgment. They cannot read images and cannot catch a
client described without its name.

| Layer | What it does | When it runs |
|---|---|---|
| `CLAUDE.md` | Tells Claude Code to use synthetic data only and never write real names, client details, or internal links | Every Claude Code session in this repo |
| `.claude/settings.json` | Turns on the git hooks below automatically, and stops Claude from skipping them with `--no-verify` | When you open the repo in Claude Code |
| `.gitignore` | Keeps Office files, PDFs, data exports, transcripts, images outside `docs/images/`, `.env` files, and local settings out of git | Always |
| Pre-commit hook | Blocks the commit if staged files contain: any term on the private list, email addresses, phone numbers, ID numbers, API keys or secrets, internal document links, confidentiality markings, blocked file types, or files over 1 MB. Also blocks commits made with a non-`noreply` email | Every `git commit` |
| Commit-message hook | Runs the same content checks on your commit message | Every `git commit` |
| CI workflow (`data-guard`) | Re-runs the scan on the full repository and its whole history on every push and pull request. Output is redacted so it never prints the matched text | Every push and pull request |

**The private term list** lives in `.guardrails/denylist.local.txt` on your machine (and as a GitHub
Actions secret for CI). It holds the names that must never appear here: clients, people, the firm.
It is **never** committed, because a list of client names in a public repo would be the very leak
we are trying to prevent. Get it from the internal team channel; see
`.guardrails/denylist.example.txt` for the format.

## If a guard blocks your commit

1. Read the message: it names the file, the line, and the rule.
2. Remove or replace the content with synthetic data, then commit again.
3. If you think it is a false positive, ask the repo owner to adjust the rule.
4. **Never bypass the hooks** (`git commit --no-verify`). Bypassing is treated the same as leaking.

## If something sensitive gets pushed

Speed matters more than anything else here.

1. **Stop.** Don't push anything else, and don't try to fix it by deleting the file in a new commit
   (the old version stays in history).
2. **Tell the repo owner immediately**, through an internal channel. Don't describe the content in a
   GitHub issue or pull request.
3. The repo owner will: make the repo private while cleaning up, rewrite history to remove the
   content, ask GitHub Support to purge cached views, and check for forks.
4. If a credential leaked, revoke or rotate it right away; assume it has already been copied.
5. The owner will notify the hackathon organizers and follow firm policy for reporting a
   confidentiality incident.

## Changing the guards

Changes to `DATA_POLICY.md`, `CLAUDE.md`, `.githooks/`, `scripts/`, `.claude/`, `.github/`, and
`.gitignore` require the repo owner's review (see `.github/CODEOWNERS`).
