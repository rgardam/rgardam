---
title: I’m open-sourcing my build engine
summary: AI agents write code faster than anyone can check it. My build engine is a software factory that plans, tests, reviews and merges their work, and asks me only what’s mine to answer.
date: 2026-12-30
updated: 2027-01-02
topic: agents
featured: true
---

Uber’s engineers work with AI agents every day, and Uber has
[shown what that broke](https://eng.uber.com/slides/portcon/deck.html). There are 60%
more pull requests per engineer, and the median one takes twice as long to land. At the
Monday peak, the merge queue went from 10 minutes to 3.5 hours. In their words, “Queues
built for human pace jam at agent pace.”

I’m not Uber, and I had the same jam. My queue was me. An agent will tell you it’s done
when its test can’t fail, when it fixed the wrong thing, or when another change has just
broken it on `main`. So somebody plans the work, reads every line, runs the tests, merges
in the right order and steps in whenever something gets stuck. With one agent, that’s a
job. With several, everything waited for me.

Uber’s answer is a **software factory**. Instead of sitting with an agent, you set up a
line. Agents plan, build, check and review each change and hand it to the next step.
People say what should be built and why, and look at the changes that carry a risk. It’s
[how Uber works now](https://www.uber.com/us/en/blog/efficient-software-factory/): more
than 70% of its pull requests are attributed to agents.

More agents don’t make a factory, though. They only make more to check. The hard part is
what stands between them: something that tests each step, sends the work back when it
isn’t good enough, clears the jams, and knows when to ask a person. Uber has whole teams
building that.

The [build engine](https://github.com/Loomia-AI/build-engine) is a software factory that
fits on one Linux machine. It takes a piece of work from an idea to a merged pull
request, with your own Claude sign-in, against your own repositories. I’m making it open
source through [Loomia](https://github.com/Loomia-AI).

If you only read two parts, make it the
[staff engineer](#a-staff-engineer-you-talk-to-over-mcp) that you talk to over
MCP, and the [daily retro](#it-improves-itself), where the engine proposes changes
to itself and then checks whether they helped.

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

The dispatcher starts the most urgent item that’s ready. It runs one at a time until
you raise that, and holds back when the machine is short of memory or you’re close to
your Claude usage limit.

## Ten good changes aren’t a feature

For a while, a brief was all an agent got. It knew its own change and the code, and
nothing about what the change was for or what was being built next to it. The
dispatcher was no better. It went by priority and age, so it could start a bit of
everything and finish nothing that anyone could use.

So the work now has three levels:

- a **feature** is something a person can do once it’s done, such as “You can find any
  note”;
- an **epic** is a body of work inside a feature that takes several changes;
- an **issue** is one change that can be merged by itself.

Only issues get built, and the levels above them steer how:

- **The agents** see what the feature and the epic are for, with a line for each
  change beside theirs: what’s being built, what’s next, and what’s already merged,
  with the files it touched. That part is at most 6 KB, and it’s background only. It never
  widens what a change may touch.
- **The dispatcher** finishes what it started. Between two items of the same priority,
  the one whose epic is under way goes first, and then the one whose feature is.
- **Decisions** travel down. Answer a question for a feature once, and the answer
  reaches every open item below it.

![The dashboard’s Graph page with one feature open: Your notes are yours to take with you. Inside it, the epic Export holds two issues, and Export a folder as one file has to be merged before Export every folder at once.](../../images/build-engine/graph.png "Open a feature to see its epics, and an epic to see what waits on what. All the screenshots here come from the engine’s trial mode: the workflows are real, but the items and words are made up, and no model was called.")

## Planning

![A pack of knowledge goes to the planner, then to fixed checks, then for riskier plans to a second model, and then the plan is approved. Refused plans go back to the planner.](diagram:plan "Nothing gets built until the plan holds up.")

A wrong plan is the most expensive mistake, because everything after it is built
well and is still wrong. So the plan gets tested before any code exists.

The planner gets a pack: the brief, the rules, the decisions that apply, and what
earlier builds learned about those files. It can read the code but not change it.
It answers with a list of files and one check for each “Done when” line.

Then plain code tries to knock the plan down. Is every file in scope? Does it
exist? Can each check fail at all? A `grep` that already passes today proves
nothing, so it’s refused. So is a `node --test` name filter that only counts passes,
because Node reports a pass for the file even when the filter matched no test. The check
has to look for the title of the test itself. Work that’s too big for one go gets split
into two to five smaller items.

Having a second model read every plan would be slow and mostly wasted. It only
reads the ones where a mistake would spread: the hard ones, the large ones, and
the ones that touch things like sign-in or the database.

## Building

![The builder makes a change, the gate runs your checks, a reviewer reads it and local CI runs the project’s tests, then it merges. Anything that fails goes back to the builder. After three rounds it is held for a person.](diagram:build "Every step judges the same commit.")

An agent that checks its own work tends to find that it did well, so building and
judging are kept apart:

- **The builder** works in a checkout of its own.
- **The gate** runs your “Done when” checks in a sandbox that can’t see your home
  folder, your keys or your GitHub login.
- **The reviewer** is a new session that never saw the build, so it reads the code
  and not the excuses. It can be another company’s model.
- **Local CI** runs your GitHub workflow’s jobs on your own machine, apart from
  any that need Docker. Those wait for a person.

Whatever fails goes back to the builder with a note that says why. After three
rounds the engine stops and asks.

That leaves a quieter problem. An agent that misreads the brief will also write tests
that agree with its misreading. So the checks are settled in the plan, before the
builder starts. For behaviour that no test can pin down, such as how a model answers a
person, a project can add scenarios of its own. The planner, the builder and the
reviewer never see what’s in them, so nobody can build to the test.

![One build as a timeline in Temporal: a build, a gate that fails, a second build, a gate that passes, a review, local CI, and then the merge.](../../images/build-engine/build.png "One build from the trial, as Temporal recorded it. The first gate fails, so there’s a second build. After that come the review, the turn to merge, local CI and the merge itself.")

A small change takes about ten minutes. A real one can take an hour or two.

## Merging

![A change takes its turn, brings in main, runs local CI, opens a pull request and merges. If main had moved, the gate, the review and CI run again side by side.](diagram:merge "What was tested is exactly what gets merged.")

Two changes can each pass and still break each other. So changes take turns. The
one whose turn it is brings in the latest `main` first, and if that changed
anything, all the judging runs again on the result. Only then does it open a
pull request and squash it in, with the test and review reports attached.

The lights are on to begin with. Merging is off when you first set it up, and you turn
it on once you’ve read what it built and you’re happy with it.

## A staff engineer you talk to over MCP

Every factory line jams. A plan needs an answer, a build fails for the third time,
a test on `main` turns red for no obvious reason. Somebody had to sit in front of
the engine for that, and it was me.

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
a check that it hasn’t seen work. Those limits are in code, not in its prompt. It’s
optional, and `npm run staff -- start` starts it.

When nothing is stuck, it tidies up. Once a day it puts loose items under the feature
they belong to, and looks at the features and epics whose work has all been merged. If one
is complete, it closes it and says what you can do now. If something’s missing, it files
that. Whatever a person has put somewhere stays there until somebody asks.

![The dashboard’s Staff page: two things the staff engineer did, a message that it answered and a plan’s split that it accepted, each with a sentence that says why.](../../images/build-engine/staff.png "Everything it does, and why, is on the dashboard.")

The same MCP server is how work gets in. Anyone you give a key can suggest a
change from their own Claude Code or Codex. Their agent reads the tree of features first
and says where the change belongs, and it waits until the staff engineer or you have
read it.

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

A factory that never changes makes the same mistakes, only faster. So once a day the
engine holds a retro on its own work, and the thing it tries to improve is itself.

![The engine measures the last day’s runs, the retro finds what cost the most and proposes a change that names a number it should move. You or the staff engineer say yes or no, and the engine builds it. The next day it checks whether the number moved.](diagram:retro "The loop closes: each change to the engine is judged by the next retro.")

First, code measures the day: what got merged, how long it took, what was sent
back and by which step, what waited for what, and how often someone had to step
in. It counts by feature too, because a busy day can hide the one thing that hasn’t
moved. Then one agent reads those numbers and the engine’s own source, and looks
for the cause of whatever cost the most.

![The top of the dashboard’s Retro page: eight changes merged, up from five. By feature, You can find any note came furthest with five merged, and Your notes are yours to take with you stands still with four open and none merged.](../../images/build-engine/retro-day.png "A made-up day. Eight changes merged looks good, until you see that one feature got none of them.")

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

![Further down the Retro page. The last change helped: the full test run sent back one change, down from six. A new proposal asks for a number when a brief says fast or small.](../../images/build-engine/retro.png "The same day, further down: yesterday’s change is graded first, then what slowed things down, then what to change next.")

A proposal is only a proposal. It’s filed as a decision, and somebody has to say
yes. If it would weaken a test, a review or a safety rule, that somebody is you.

Give the engine its own repository to work in, and it builds what you accepted
like any other change: a plan, a build, a gate, a review. Before the new version takes over, its tests run and every run
in progress is replayed against it. If anything fails, the old version stays.

That’s how it gets built now. As of 2 January, the engine had built 14 of its last 15
merged changes itself, features and epics included. One of them came straight out of its
own retros: the plan checks were sending back good plans over their wording, and letting
through a `node --test` filter that proved nothing. Another was a repair to the retro,
whose agent wasn’t starting.

## Try it

You need a Linux machine that stays on, with 8 GB of memory free, and a Claude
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
