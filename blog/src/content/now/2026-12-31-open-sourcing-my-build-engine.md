---
title: I’m open-sourcing my build engine
summary: You give it a brief. AI agents plan, build and review the change, and tests decide whether it gets merged.
date: 2026-12-31
---

I’m making my [build engine](https://github.com/rgardam/build-engine) open
source. You give it a piece of work, and it takes that work from an idea to a
merged pull request. AI agents plan it, build it and review it. Tests decide
what gets in.

You run it on your own Linux machine, with your own Claude sign-in, against
your own repositories.

## It starts with a brief

A brief says why, what, and how you’ll know it’s done:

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

The “Done when” lines matter most, because each one becomes a check. Most of
them are commands that the engine runs itself. Some can only be judged by a
person, and those wait for one.

## Then it goes through these steps

1. **Plan.** One agent reads the code and writes a plan. It can’t change
   anything. Fixed checks, with no AI in them, throw out a plan that can’t
   work, and a second model reads the riskier ones.
2. **Build.** Another agent makes the change in its own checkout.
3. **Judge.** The checks run in a sandbox, a separate session that never saw
   the build reviews the change, and the project’s CI runs on your machine. All
   three look at the same commit.
4. **Fix.** Whatever fails goes back to the builder, for three rounds at most.
   After that it stops and asks.
5. **Merge.** Changes go in one at a time, the most urgent first.

A small change takes about ten minutes. A real one can take an hour or two.

## Agents don’t get the last word

Agents propose, and ordinary code decides what happens. The agent that handles
day-to-day questions, for example, can only suggest actions from a fixed list.
A plain program checks each one before it’s carried out. The agent can’t answer
for the owner, or tick off a check that it hasn’t seen work.

Merging is off when you first set it up. You turn it on once you’ve read what
it built and you’re happy with it.

## It keeps going

Every step is recorded in [Temporal](https://temporal.io), so a restart doesn’t
lose work, and you can read back exactly what happened in any run.

Once a day it can also look at its own work: what each change cost, where
things got stuck, and what to do about it. It suggests up to three improvements
to itself. The ones that are accepted go through the same steps as everything
else, because the engine’s own repository is one of those it builds in.

## Try it

You need a Linux machine that stays on, with 8 GB of memory free, and a Claude
sign-in. It’s most at home with JavaScript and TypeScript.

The setup guide is written for an agent, so the quickest way is to open Claude
Code on that machine and say:

```text
Read https://github.com/rgardam/build-engine/blob/main/docs/set-up.md
and set up a build engine for me.
```

It asks you a few questions first, and takes about half an hour. If something
breaks or doesn’t make sense, please
[open an issue](https://github.com/rgardam/build-engine/issues).
