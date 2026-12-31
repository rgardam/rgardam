import { readFileSync } from 'node:fs';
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

const escape = (text) => text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;');
const drawing = (name) => readFileSync(new URL(`./src/diagrams/${name}.svg`, import.meta.url), 'utf8');

// An image on a line of its own becomes a figure, with its title as the caption.
// ![What it shows](diagram:name "Caption") puts src/diagrams/name.svg in the page
// itself, so it has the site's font and colours, and name-small.svg on a phone.
const figures = {
  name: 'figures',
  element: {
    filter: ['p'],
    visit(node, ctx) {
      const [image] = node.children;
      if (node.children.length !== 1 || image.tagName !== 'img') return;
      const { src = '', alt = '', title } = image.properties;
      const caption = title ? `<figcaption>${escape(title)}</figcaption>` : '';
      const name = /^diagram:([a-z-]+)$/.exec(src)?.[1];
      if (name) {
        const svg = (file, size) => drawing(file).replace('<svg ', `<svg class="${size}" role="img" aria-label="${escape(alt)}" `);
        ctx.replaceNode(node, {
          type: 'raw',
          value: `<figure class="diagram">${svg(name, 'wide')}${svg(`${name}-small`, 'small')}${caption}</figure>`,
        });
        return;
      }
      const children = [{ ...image, properties: { ...image.properties, title: undefined } }];
      if (title) children.push({ type: 'element', tagName: 'figcaption', properties: {}, children: [{ type: 'text', value: title }] });
      ctx.replaceNode(node, { type: 'element', tagName: 'figure', properties: {}, children });
    },
  },
};

export default defineConfig({
  site,
  base: base || '/',
  trailingSlash: 'always',
  integrations: [sitemap()],
  markdown: {
    processor: satteri({ hastPlugins: [linksFromBase, figures] }),
    shikiConfig: {
      themes: { light: 'github-light-high-contrast', dark: 'github-dark-high-contrast' },
      defaultColor: false,
    },
  },
});
