---
name: write-post
description: Write, edit or review a post for Rob Gardam's blog the way he wants it - the reader feels why he had to solve the problem, and gets his decisions ready-made, without the post ever announcing that. Use this whenever Rob asks for a blog post, a tutorial, a "now" update, a write-up or an announcement of something he built, asks to change, check or shorten an existing post, or says to put something on the blog, even if he doesn't mention how it should be written.
---

# Write a post the way Rob does

## What he asked for

> For all of my blog posts I want you to create a consistent theme for why I am trying to solve this.
> It should be so obvious to the reader as to why I need to solve this problem and how me solving it
> means that they don't have to ever make a large number of decisions for themselves. I've solved the
> problem for them and they get the why. It should still be deeply technical but very focused.

And when a first attempt turned that into a fixed format:

> You've made the format far too obvious with the headings. Be more subtle and include it in the post
> rather than smashing the reader over the head with the notion of the decisions and the big why
> statement.

Both hold at once. The why and the decisions carry the whole post, and the reader should never notice
them being delivered. They notice that they recognise the problem, and that every question they were
about to ask has just been answered.

## Before you write

Work out these three things for yourself. They're your notes, not sections of the post.

1. **What goes wrong without this?** Something a reader would recognise from their own week.
2. **Why isn't the obvious fix enough?**
3. **Which decisions did solving it settle?** What was picked, what was ruled out, which defaults were
   set, what went wrong along the way.

Get them from the real thing: the code, the docs, the commit history, the measurements, and Rob. The
"alternatives considered", "limits" and "why" parts of a repo's docs are usually the best source.

Don't invent a motive, a number or a mishap, because the post is in Rob's name. If the why isn't
written down anywhere, ask him one short question. If he isn't there to ask, write what the sources
support, and tell him which lines are your reading of his reasons.

Then look at the posts that exist already. If one covers the same problem, extend that one. Two posts
on one subject split the why in half.

## Put the why in the story

Open with the problem as it feels, and go straight on to why the obvious fix doesn't help and what Rob
did about it. Three or four short paragraphs, with no heading over them and no sentence that says "this
is why". If the problem is described well, nobody needs to be told that it had to be solved.

**Not this:** "I've been running Backstage as separate services instead of one big backend. The proof of
concept has six backends, a router and a gateway." It's about what was built.

**Nor this:** "## Why I had to solve this. Every team that outgrows one backend would have to work this
out again, so I've worked it out for you." It's about the post.

**This:** "Backstage is meant to speed up every team you have. Run it as one big backend and it ends up
slowing them all down together. A one-line change to search redeploys the catalog, sign-in and
everything else, so every team waits on the same release." It's about the reader's week.

## Put each decision where it comes up

Settle a decision at the moment the reader would have to make it, with the reason in the same breath,
and move on:

- "Search goes first, because it only reads from the other plugins: if you get it wrong, you lose search
  and nothing else."
- "One Postgres server is enough, because Backstage gives each plugin a database of its own on it."
- "After three rounds the engine stops and asks."

Don't collect them in a table or a list of "decisions", don't count them, and don't tell the reader that
they've been spared something. Phrases such as "you don't have to decide", "I've made the choice for you"
and "so you don't have to" give the game away. One may slip into a whole post. Two are a pattern.

What was tried and didn't work can have its own list near the end, when readers will meet the same
suggestions elsewhere.

## Shape

Let the subject choose the headings. Name what each section is about ("Put a gateway in front", "The
catalog is the hard one"), and don't reuse a set of headings from post to post. The theme is consistent
because every post is built on the same thinking, not because they look alike.

Begin a technical section with what would go wrong without it, in a sentence or two, and then show how
it works. Vary how you do that, or it turns into a tic. If you can't say what would go wrong, cut the
section.

## Deeply technical

The reader is an engineer. Show the real config, commands, error messages and numbers, and explain the
mechanism: what reads what, in which order, and why it fails otherwise. Say what the choice costs, and
when somebody shouldn't bother with it. That's what makes the rest believable.

In a tutorial, run the steps from a clean start before you publish them, and paste the output you got.
Traps turn up that way, and one that the reader gets to skip is among the best things a post can give.
Set `testedOn` to what it was run on, and never to what it wasn't.

If you couldn't run the steps, or something in the post still needs Rob to check it, set `draft: true`
and tell him what's open. Otherwise it goes live with the next push.

## Very focused

One problem for each post. When a paragraph doesn't show why, settle something or help the reader use
the result, take it out. Link to the repo for the rest.

## How it sounds

- First person, plain and direct, in short sentences. Contractions are fine.
- No company language: not "leverage", "passionate about", "innovative" or "seamless". Rob has turned
  down lines like that.
- No selling. Say what it does, and let the reasons do the work.
- No decorative pictures. A diagram or a screenshot earns its place when it explains a mechanism faster
  than a paragraph would.

The `summary` gives the problem first and then what Rob did about it, in one or two short sentences.

## What stays out

The blog's repository is public, drafts included. Leave out anything about an employer's or client's
systems, private projects, keys, internal addresses and other people's names, unless Rob says in this
conversation that it can go in.

## Before you show it

Read it once as somebody who has never heard of the project, and ask:

- By the end of the opening, would I want this solved?
- While following it, did I ever have to stop and choose something with no advice?
- Could I point at the sentence where the post explains its own purpose? If so, take it out.

In Rob's blog repository, `blog/README.md` says how to add a post, a diagram or an image, and how to
build the site. The posts in `blog/src/content` are examples.

Tell Rob which reasons are your reading and not his own words, so that he can correct them.
