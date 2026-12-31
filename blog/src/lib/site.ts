import { getCollection } from 'astro:content';

export const SITE = {
  title: 'Rob Gardam',
  description:
    "CTO at Loomia, working on agentic flows and tools that help developers move faster. Updates on what I'm building, and tutorials.",
  github: 'https://github.com/rgardam',
  linkedin: 'https://www.linkedin.com/in/robgardam',
  source: 'https://github.com/rgardam/rgardam/blob/main/blog/src/content',
};

/** A path on this site, under the base it is served from */
export function link(path = ''): string {
  return `${import.meta.env.BASE_URL.replace(/\/$/, '')}/${path}`;
}

const day = new Intl.DateTimeFormat('en-GB', {
  day: 'numeric',
  month: 'short',
  year: 'numeric',
  timeZone: 'UTC',
});
export const formatDate = (date: Date) => day.format(date);

// Drafts show up in `npm run dev` only
const visible = ({ data }: { data: { draft: boolean } }) => import.meta.env.DEV || !data.draft;

/** Every update and tutorial, newest first */
export async function getPosts() {
  const posts = [
    ...(await getCollection('now', visible)),
    ...(await getCollection('tutorials', visible)),
  ];
  return posts.sort((a, b) => b.data.date.valueOf() - a.data.date.valueOf() || a.id.localeCompare(b.id));
}
export type Post = Awaited<ReturnType<typeof getPosts>>[number];

export const postLink = (id: string) => link(`blog/${id}/`);

export function readingMinutes(markdown = ''): number {
  return Math.max(1, Math.round(markdown.split(/\s+/).length / 200));
}
