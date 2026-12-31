import rss from '@astrojs/rss';
import type { APIContext } from 'astro';
import { getTutorials, getUpdates, link, SITE } from '../lib/site';

export async function GET(context: APIContext) {
  const items = [
    ...(await getTutorials()).map(({ id, data }) => ({
      title: data.title,
      description: data.summary,
      pubDate: data.date,
      link: link(`tutorials/${id}/`),
    })),
    ...(await getUpdates()).map(({ id, data }) => ({
      title: data.title,
      description: data.summary,
      pubDate: data.date,
      link: link(`now/${id}/`),
    })),
  ].sort((a, b) => b.pubDate.valueOf() - a.pubDate.valueOf());

  return rss({
    title: SITE.title,
    description: SITE.description,
    site: new URL(link(), context.site),
    items,
  });
}
