import rss from '@astrojs/rss';
import type { APIContext } from 'astro';
import { getPosts, link, postLink, SITE } from '../lib/site';

export async function GET(context: APIContext) {
  const items = (await getPosts()).map(({ id, data }) => ({
    title: data.title,
    description: data.summary,
    pubDate: data.date,
    link: postLink(id),
  }));

  return rss({
    title: SITE.title,
    description: SITE.description,
    site: new URL(link(), context.site),
    items,
  });
}
