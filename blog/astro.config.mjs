import { defineConfig } from 'astro/config';
import { satteri } from '@astrojs/markdown-satteri';
import sitemap from '@astrojs/sitemap';

// The deploy workflow sets both from the repository's GitHub Pages settings,
// so a custom domain or another repository name needs no change here.
const site = process.env.SITE_ORIGIN || 'https://rgardam.github.io';
const base = process.env.BASE_PATH ?? '/rgardam';

// Posts link to each other as /tutorials/some-post/, wherever the site lives
const linksFromBase = {
  name: 'links-from-base',
  element: {
    filter: ['a'],
    visit(node, ctx) {
      const href = node.properties.href;
      if (typeof href === 'string' && /^\/(?!\/)/.test(href)) {
        ctx.setProperty(node, 'href', base.replace(/\/$/, '') + href);
      }
    },
  },
};

export default defineConfig({
  site,
  base: base || '/',
  trailingSlash: 'always',
  integrations: [sitemap()],
  markdown: {
    processor: satteri({ hastPlugins: [linksFromBase] }),
    shikiConfig: {
      themes: { light: 'github-light-high-contrast', dark: 'github-dark-high-contrast' },
      defaultColor: false,
    },
  },
});
