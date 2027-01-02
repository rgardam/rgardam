import { defineCollection } from 'astro:content';
import { glob } from 'astro/loaders';
import { z } from 'astro/zod';
import { TOPICS } from './lib/topics';

const topic = z.enum(Object.keys(TOPICS) as [keyof typeof TOPICS]);
/** Shown under "Start here" on the front page */
const featured = z.boolean().default(false);

/** Short, dated updates on what I'm working on */
const now = defineCollection({
  loader: glob({ pattern: '**/*.md', base: './src/content/now' }),
  schema: z.object({
    title: z.string(),
    /** Shown in lists, and on the Now page in place of a longer update's text */
    summary: z.string().optional(),
    date: z.coerce.date(),
    topic,
    featured,
    updated: z.coerce.date().optional(),
    draft: z.boolean().default(false),
  }),
});

/** Step-by-step write-ups that someone else can follow */
const tutorials = defineCollection({
  loader: glob({ pattern: '**/*.md', base: './src/content/tutorials' }),
  schema: z.object({
    title: z.string(),
    summary: z.string(),
    date: z.coerce.date(),
    topic,
    featured,
    updated: z.coerce.date().optional(),
    /** What it was run on, so readers can tell whether it fits them */
    testedOn: z.string().optional(),
    draft: z.boolean().default(false),
  }),
});

export const collections = { now, tutorials };
