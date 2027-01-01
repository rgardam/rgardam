#!/usr/bin/env node
// Starts a new post:
//   npm run new now "Moved the build cache"
//   npm run new tutorial "Cache Docker layers in CI"
import { writeFile } from 'node:fs/promises';

const [kind, ...words] = process.argv.slice(2);
const title = words.join(' ').trim();
const slug = title
  .normalize('NFKD')
  .toLowerCase()
  .replace(/[\u0300-\u036f'’]/g, '')
  .replace(/[^a-z0-9]+/g, '-')
  .replace(/^-|-$/g, '');

if (!['now', 'tutorial'].includes(kind) || !slug) {
  console.error('Usage: npm run new now "Title"\n       npm run new tutorial "Title"');
  process.exit(1);
}

const d = new Date();
const pad = n => String(n).padStart(2, '0');
const today = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;

const posts = {
  now: {
    path: `src/content/now/${today}-${slug}.md`,
    text: `---
title: ${JSON.stringify(title)}
date: ${today}
summary: One sentence for the lists.
topic: agents # or platforms, linux
---

What goes wrong without this? Say it the way a reader would feel it.

## Why I had to solve this

## What you don’t have to decide

| The question | My answer, and why |
| --- | --- |
|  |  |
`,
  },
  tutorial: {
    path: `src/content/tutorials/${slug}.md`,
    text: `---
title: ${JSON.stringify(title)}
summary: One sentence on what the reader ends up with.
date: ${today}
topic: agents # or platforms, linux
testedOn: Which versions you ran this on
draft: true # delete this line to publish
---

What goes wrong without this? Say it the way a reader would feel it.

## Why I had to solve this

## What you don’t have to decide

| The question | My answer, and why |
| --- | --- |
|  |  |

## Before you start

## First step

## Check that it works
`,
  },
};

const { path, text } = posts[kind];
try {
  // wx: never overwrite an existing post
  await writeFile(new URL(`../${path}`, import.meta.url), text, { flag: 'wx' });
} catch (error) {
  if (error.code !== 'EEXIST') throw error;
  console.error(`blog/${path} already exists`);
  process.exit(1);
}
console.log(`Created blog/${path}`);
