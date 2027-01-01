---
title: I’m open-sourcing my build engine
summary: AI agents write code faster than anyone can check it. This engine plans, tests, reviews and merges their work, so you don’t have to work out how.
date: 2026-12-31
topic: agents
featured: true
---

AI agents are good at writing code. They’re much worse at knowing when it’s
wrong. An agent will tell you it’s done when its test can’t fail, when it fixed
the wrong thing, or when another change has just broken it on `main`.

So you plan the work, read every line, run the tests, merge in the right order
and step in whenever something gets stuck. With one agent, that’s a job. With
several, you’re what everything waits for.

## Why I had to solve this

I wanted to hand over a piece of work and get back a merged change that I could
trust, without sitting next to it.

A better agent doesn’t get you there. It writes faster, and the pile to check
grows. What’s missing is everything around the agent: who checks the work, what
they check it against, what happens when it fails, and when to ask a person.

I’ve answered those questions once, in code. I’m open-sourcing the result as the
[build engine](https://github.com/Loomia-AI/build-engine), through
[Loomia](https://github.com/Loomia-AI). You write down what you want, and it
takes that from an idea to a merged pull request. It runs on your own Linux
machine, with your own Claude sign-in, against your own repositories.

## What you don’t have to decide

| If you built this yourself | What the engine does |
| --- | --- |
| When is a change done? | When checks that were able to fail have passed. The agent’s word doesn’t count. |
| Who reviews an agent’s code? | A new session that never saw the build, so nothing marks its own homework. |
| Where does that code run? | In a sandbox that can’t see your keys, your home folder or your GitHub login. |
| How often may it retry? | Three rounds. Then it stops and asks, instead of spending more on the same problem. |
| What if two good changes break each other? | They merge one at a time, and each is tested again on the latest `main`. |
| How many run at once? | One, until you raise it. It holds back when memory or your Claude limit runs low. |
| Which questions are worth your time? | Money, accounts and what people see. The rest gets settled without you. |
| What if the machine restarts? | Nothing is lost. Each step is on record, and the work carries on. |

The rest of this post is how each of those works, and why I chose it.

## The whole thing on one page

![A work item goes to the dispatcher, then through a plan and a build to a merge. A staff engineer, decisions, a nightly run and a daily retro work around that line, and feed answers and new work back in.](diagram:map "The line at the top is one change. The boxes below it keep the line moving.")

The colours are the main idea. **Agents propose, and ordinary code decides what
happens next.** An agent can be talked into things, and code can’t, so no agent
can merge a change or sign off its own work.

It all runs as workflows in [Temporal](https://temporal.io), which records each
step. That’s why a restart loses nothing, and why you can read back exactly what
happened in any run.

## It starts with a brief

Ask an agent for something vague and you get something plausible. So a brief has
to say why, what, and how you’ll know it’s done:

```markdown
# T1 The next high water

**Why:** `tide` says how high the water stands at an hour. Somebody who
wants to swim asks the other way round.

**Build.** A function `nextHigh(hour)` in `src/tide.js` gives the hour of
the next high water after `hour`, and `node src/cli.js next <hour>` prints it.

**Done when:**
- `node src/cli.js next 4` prints `15.42 h`;
- `npm test` passes, with a new test for the line above.
```

Each “Done when” line becomes a check. Most are commands that the engine runs
itself. A line that only a person can judge waits for a person.

You don’t pick what runs next either. The dispatcher starts the most urgent item
that’s ready.

![The dashboard’s Graph page: a decision about deleted notes blocks the item Undo a deleted note, and Export a folder as one file blocks Export every folder at once.](../../images/build-engine/graph.png "The dashboard shows what waits on what. All the screenshots here come from the engine’s trial mode: the workflows are real, but the items and words are made up, and no model was called.")

## Planning

![A pack of knowledge goes to the planner, then to fixed checks, then for riskier plans to a second model, and then the plan is approved. Refused plans go back to the planner.](diagram:plan "Nothing gets built until the plan holds up.")

A wrong plan is the most expensive mistake, because everything after it is built
well and is still wrong. So the plan gets tested before any code exists.

The planner gets a pack: the brief, the rules, the decisions that apply, and what
earlier builds learned about those files. It can read the code but not change it.
It answers with a list of files and one check for each “Done when” line.

Then plain code tries to knock the plan down. Is every file in scope? Does it
exist? Can each check fail at all? A `grep` that already passes today proves
nothing, so it’s refused. So is a `node --test` name filter that doesn’t say what
it expects to see, because it passes even when it matches no test. Work that’s too
big for one go gets split into two to five smaller items.

Having a second model read every plan would be slow and mostly wasted. It only
reads the ones where a mistake would spread: the hard ones, the large ones, and
the ones that touch things like sign-in or the database.

## Building

![The builder makes a change, the gate runs your checks, a reviewer reads it and local CI runs the project’s tests, then it merges. Anything that fails goes back to the builder. After three rounds it is held for a person.](diagram:build "Every step judges the same commit.")

An agent that checks its own work will find that it did well. So building and
judging are kept apart:

- **The builder** works in a checkout of its own.
- **The gate** runs your “Done when” checks in a sandbox that can’t see your home
  folder, your keys or your GitHub login.
- **The reviewer** is a new session that never saw the build, so it reads the code
  and not the excuses. It can be another company’s model.
- **Local CI** runs your GitHub workflow’s jobs on your own machine, apart from
  any that need Docker. Those wait for a person.

Whatever fails goes back to the builder with a note that says why. After three rounds the engine
stops and asks.

![One build as a timeline in Temporal: a build, a gate that fails, a second build, a gate that passes, a review, local CI, and then the merge.](../../images/build-engine/build.png "One build from the trial, as Temporal recorded it. The first gate fails, so there’s a second build. After that come the review, the turn to merge, local CI and the merge itself.")

A small change takes about ten minutes. A real one can take an hour or two.

## Merging

![A change takes its turn, brings in main, runs local CI, opens a pull request and merges. If main had moved, the gate, the review and CI run again side by side.](diagram:merge "What was tested is exactly what gets merged.")

Two changes can each pass and still break each other. So changes take turns. The
one whose turn it is brings in the latest `main` first, and if that changed
anything, all the judging runs again on the result. Only then does it open a
pull request and squash it in, with the test and review reports attached.

You shouldn’t have to trust any of this on day one. Merging is off when you first
set it up, and you turn it on once you’ve read what it built and you’re happy
with it.

## A staff engineer you talk to over MCP

Things still get stuck. A plan needs an answer, a build fails for the third time,
a test on `main` turns red for no obvious reason. Somebody had to sit in front of
the engine for that, which was the very thing I was trying to get away from.

So there’s a staff engineer inside: an agent that looks at what’s stuck every
couple of minutes, reads the code and the logs, and gets it going.

![You talk to the staff engineer from Claude Code over MCP. What it wants to do goes through a rule check, and is then carried out. Refusals go back to it with the reason, and what it did goes into a log you can read.](diagram:staff "The staff engineer suggests. A plain program checks each step before it happens.")

The engine has its own MCP server, so you add it to Claude Code and talk to
the staff engineer like a colleague:

```text
> staff_tell
I need the folder export before the
help page. Can it go first?

Told, as m3acf94e3. staff_log has its
answer once it has seen to it.

> staff_log
The export goes first now. The help
page was behind it already, so nothing
else moves.
- priority of dry-T104: 1
```

It can rule on a question, split an item, file a new one, change what goes first
or, if your project has one, try something out on a throwaway machine. It can’t
answer a question that’s yours, release something that you put on hold, or tick off
a check that it hasn’t seen work. Those limits are in code, not in its prompt, so
you don’t have to wonder how far it might go. It’s optional, and
`npm run staff -- start` starts it.

![The dashboard’s Staff page: two things the staff engineer did, a message that it answered and a plan’s split that it accepted, each with a sentence that says why.](../../images/build-engine/staff.png "Everything it does, and why, is on the dashboard.")

The same MCP server is how work gets in. Anyone you give a key can suggest a
change from their own Claude Code or Codex, and it waits until the staff engineer
or you have read it.

## Only some questions reach you

![A question with options is sorted by an agent and checked by code. It goes to an earlier decision, to the staff engineer, or to you.](diagram:decisions "Each question goes to whoever can answer it.")

An engine that asks about everything is only a slower way to do the work yourself.
One that never asks will sooner or later spend your money. So each question gets
sorted first:

- If you’ve already answered something like it, that answer stands.
- If it can be undone, the staff engineer decides.
- If it’s about money, accounts or what people see, it’s yours. An agent does the
  sorting, but it can’t sort away a question about money or the engine’s own safety
  rules.

![The dashboard’s Decisions page: how long does a deleted note stay, with three options, and 30 days recommended.](../../images/build-engine/decision.png "A question comes with options, a recommendation, and what’s waiting for it. You can answer from your phone.")

## It improves itself

Some of these decisions will turn out wrong, and only real work shows which. You
shouldn’t have to find them and tune them by hand. So once a day the engine holds a
retro on its own work, and the thing it tries to improve is itself.

![The engine measures the last day’s runs, the retro finds what cost the most and proposes a change that names a number it should move. You or the staff engineer say yes or no, and the engine builds it. The next day it checks whether the number moved.](diagram:retro "The loop closes: each change to the engine is judged by the next retro.")

First, code measures the day: what got merged, how long it took, what was sent
back and by which step, what waited for what, and how often someone had to step
in. Then one agent reads those numbers and the engine’s own source, and looks
for the cause of whatever cost the most.

It can propose three changes at most, and none is a fine answer. Each proposal
has to name the number that should move, and by how much. **The next retro looks
at that number and says whether the change helped.** If it didn’t, that’s on the
page too.

An agent’s first idea is usually a longer prompt. So it’s told what kind of change to
prefer, in this order:

1. remove a step that the engine doesn’t need;
2. add a check in code;
3. write a better rule for the plan or the brief;
4. only then, add a sentence to a prompt, “because prompts only grow”.

![The dashboard’s Retro page: eight changes merged, up from five. The last change helped: the full test run sent back one change, down from six. A new proposal asks for a number when a brief says fast or small.](../../images/build-engine/retro.png "A made-up day: yesterday’s change is graded first, then what slowed things down, then what to change next.")

A proposal is only a proposal. It’s filed as a decision, and somebody has to say
yes. If it would weaken a test, a review or a safety rule, that somebody is you.

Give the engine its own repository to work in, and it builds what you accepted
like any other change: a plan, a build, a gate, a review. Before the new version takes over, its tests run and every run
in progress is replayed against it. If anything fails, the old version stays.

## Try it

You bring the work, and the decisions are already made. You need a Linux machine that stays on, with 8 GB of memory free, and a Claude
sign-in. It’s most at home with JavaScript and TypeScript.

The setup guide is written for an agent, so the quickest way is to open Claude
Code on that machine and say:

```text
Read https://github.com/Loomia-AI/build-engine/blob/main/docs/set-up.md
and set up a build engine for me.
```

It asks you a few questions first, and takes about half an hour. If something
breaks or doesn’t make sense, please
[open an issue](https://github.com/Loomia-AI/build-engine/issues).
