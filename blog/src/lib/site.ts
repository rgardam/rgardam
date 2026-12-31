import { getCollection } from 'astro:content';

export const SITE = {
  title: 'Robert Gardam',
  description:
    "CTO at Loomia, working on agentic flows and tools that help developers move faster. Updates on what I'm building, and tutorials.",
  github: 'https://github.com/rgardam',
  source: 'https://github.com/rgardam/rgardam/blob/main/blog/src/content',
};

/** A path on this site, under the base it is served from */
export function link(path = ''): string {
  return `${import.meta.env.BASE_URL.replace(/\/$/, '')}/${path}`;
}

const day = new Intl.DateTimeFormat('en-GB', {
  day: 'numeric',
  month: 'long',
  year: 'numeric',
  timeZone: 'UTC',
});
export const formatDate = (date: Date) => day.format(date);

type Dated = { id: string; data: { date: Date; draft: boolean } };
// Drafts show up in `npm run dev` only
const visible = ({ data }: Dated) => import.meta.env.DEV || !data.draft;
const newestFirst = (a: Dated, b: Dated) =>
  b.data.date.valueOf() - a.data.date.valueOf() || b.id.localeCompare(a.id);

export const getUpdates = async () =>
  (await getCollection('now', visible)).sort(newestFirst);
export const getTutorials = async () =>
  (await getCollection('tutorials', visible)).sort(newestFirst);

export function readingMinutes(markdown = ''): number {
  return Math.max(1, Math.round(markdown.split(/\s+/).length / 200));
}
