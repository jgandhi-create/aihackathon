# AI Hackathon: Team Lunch Tool

> [!CAUTION]
> **This repository is PUBLIC. Anyone on the internet can read every file and every past commit.**
> Before your first commit, read [DATA_POLICY.md](DATA_POLICY.md). The short version: no client
> information, no real names, no internal documents, and no credentials. Use made-up data only.

## 1. What this is

Our firm is running an internal AI hackathon (December 2026 to mid-January 2027). Small teams each
build a working tool in **Claude Code** that improves some part of how the office orders team lunch.
This repository holds our team's work.

The point of the exercise is to learn by building: pick a real pain point, build something simple
that works, and report back on where Claude Code made things easy and where we got stuck.

## 2. The challenge

> Build a tool in Claude Code that makes some part of how we order office lunch better: collecting
> orders, tracking dietary needs, staying on budget, getting food here on time, or something else
> from the list below.

The kickoff framed six areas to consider (illustrative, not exhaustive):

| Area | Guiding question |
|---|---|
| Preferences and diets | How do people say what they like or can't eat, and does anyone have to ask twice? |
| Budget | How do we know an order fits the budget before it is placed? |
| Headcount | Who is in the office on a given day, and when do we find out? |
| Timing and delivery | When does an order need to go in for food to show up on time? |
| Vendors and variety | How are restaurants picked, and how do we avoid the same lunch every week? |
| Communication | How do people find out what is coming, flag problems, or get a reminder? |

**What the judges are looking for**

- A working tool the team built in Claude Code, ideally something none of us would have tried before
- Simple and working beats ambitious and half-finished (vibe-coding is encouraged)
- What we learned: where Claude Code helped and where we got stuck
- Optional stretch: use the Claude API to add AI features (for example, lunch suggestions based on
  what people like)

## 3. Background: how lunch ordering works today

This section summarizes a discovery interview with the office's lunch coordinator. It is written at a
general level on purpose. **Do not add names, quotes, or specifics about individuals here.**

**Current process**

1. Lunch is ordered through a third-party catering marketplace, usually 12 to 24 hours ahead. The
   main value of the marketplace is delivery; its support team also relays special requests to
   restaurants and handles refunds when something goes wrong.
2. The coordinator keeps a spreadsheet of past orders and avoids repeating a restaurant within about
   a month.
3. A morning reminder asks people to update their calendar RSVP. Headcount comes from those RSVPs,
   which the coordinator cross-checks by hand against time-off and staffing information.
4. The coordinator orders slightly above headcount, because appetites vary and caterers' "serves X"
   estimates are not reliable. Over time they have learned which restaurants over- or under-serve.
5. Occasionally lunch is individual-style (everyone submits their own order). This guarantees
   enough food but takes the coordinator more time.
6. On delivery, the coordinator watches for the notification and asks someone in the office to
   confirm it arrived.

**Pain points, in the coordinator's priority order**

1. **Headcount accuracy is the biggest time sink.** RSVPs arrive late or are wrong: people accept but
   are out, and some habitually decline but show up. With an accurate headcount, the whole process
   would take about five minutes. Being off by one person is fine; four or more matters. Changes the
   night before are actionable; changes the morning of usually are not (delivery leaves roughly
   three hours before lunch).
2. **Protein runs out while sides go to waste.** Catering portion assumptions do not match how much
   protein people actually eat. A rough estimate is that 10 to 15% of food is thrown away.
3. **Dietary needs live in one person's head.** There is no reliable written record of who can eat
   what. Special requests are added by messaging the marketplace after the order is placed.
   Restaurants that won't accommodate requests are dropped. This is a key-person risk.
4. **Feedback is informal.** It arrives as overheard comments. A restaurant is dropped only after many
   complaints. People tend to be happier when lunches skew healthier, and variety matters. The
   coordinator suggested something like a weekly "what are you craving?" input.
5. **Budget is balanced by hand.** There is a per-person cost target, managed as an average across
   lunches (some run above it, some below). Ordering extra to be safe pushes against that target.

**What is not worth fixing:** picking a restaurant and physically placing the order. Both are quick.

**Adoption insight:** unless the headcount problem is solved, a new tool is less about saving the
coordinator time and more about improving the experience for everyone else: more choice, more
variety, and less waste. Any tool has to fit into the existing workflow and give people a reason to
use it. One hypothesis for low RSVP rates: people don't want the hour blocked on their calendar.

## 4. Ground rules from the kickoff

- **Not for production.** Tools are prototypes. Nothing should be wired into internal firm systems.
  Existing Claude connectors are fine.
- **External services:** if the tool would connect to any outside service, check with the hackathon
  organizers first.
- **Ownership:** work produced here is work for hire for the firm.
- **Token spend:** plan before building (Plan mode in Claude Code) to avoid burning credits on
  rework. Organizers can provide a Claude API key if the tool needs one.

## 5. Timeline

| When | Milestone |
|---|---|
| Week of Dec 7 | Kickoff and first team huddle: agree on a problem and set a weekly check-in |
| Weeks of Dec 14 to Jan 11 | Build, with weekly check-ins (skip the holiday week) |
| Mid-January (date TBD) | Demo day: 5 minutes per team in front of the firm. Show the problem, demo the tool, share what we learned |

Prize: the winning team gets a team lunch.

## 6. Our project

_To be added once the team finalizes the problem we are tackling._

- Problem we chose:
- Who it helps:
- What version 1 does:
- How we will know it works:

## 7. Getting started (teammates)

1. Clone the repo and open the folder in the **Code tab of the Claude desktop app**. When asked,
   trust the folder; this turns on the repo's safety hooks automatically.
2. Set your commit email to your private GitHub address (find it at
   GitHub > Settings > Emails), so your work email never appears in public history:
   ```
   git config user.email "YOUR-ID+YOUR-USERNAME@users.noreply.github.com"
   ```
3. Get the team's **private term list** (client names, people's names, and other words that must
   never appear here) from the internal team channel, and save it as
   `.guardrails/denylist.local.txt`. That file is git-ignored and must never be committed.
4. Read [DATA_POLICY.md](DATA_POLICY.md). Then build.

## 8. Repository layout

| Path | Purpose |
|---|---|
| `DATA_POLICY.md` | What can and cannot go in this public repo, and what to do if something slips |
| `CLAUDE.md` | Standing instructions Claude Code reads every session in this repo |
| `.githooks/` | Pre-commit and commit-message checks that block sensitive content |
| `scripts/scan-sensitive.sh` | The scanner used by the hooks and by CI |
| `.github/workflows/data-guard.yml` | Re-runs the scanner on every push and pull request |
| `data/sample/` | The only place sample data files may live; synthetic data only |
