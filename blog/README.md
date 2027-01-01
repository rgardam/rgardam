# Blog

Every post is a Markdown file. Push it to `main` and the site updates itself.

| Kind     | For                                   | Folder                  |
| -------- | ------------------------------------- | ----------------------- |
| Now      | A short update on what I'm working on | `src/content/now`       |
| Tutorial | Something others can follow           | `src/content/tutorials` |

Both kinds are listed on the Blog page. The Now page has the updates only, and shows short ones in full.

## Write a post

```sh
npm install   # the first time
npm run new now "Moved the build cache"
npm run new tutorial "Cache Docker layers in CI"
npm run dev   # preview at http://localhost:4321/rgardam/
```

Then commit and push. You can also write one in the browser: open the folder
on GitHub, choose **Add file**, and copy the few lines between the `---` marks
from another post.

Every post has the same start, and `npm run new` sets it up:

1. **The problem**, the way a reader would feel it.
2. **Why I had to solve this.** It should be obvious by the end.
3. **What you don't have to decide.** A table with each decision I've already made, and why.

The technical part comes after that. Start each section with the problem it solves, and cut what
doesn't help the reader skip a decision.

- `draft: true` keeps a post off the site. It still shows in `npm run dev`, and
  anyone can read it in this repository, because the repository is public.
- Put images in `src/images/` and link them as `![What it shows](../../images/image.png "Caption")`.
- A diagram is two SVG files in `src/diagrams/`: `name.svg` and, for phones, `name-small.svg`. Link it as
  `![What it shows](diagram:name "Caption")`. The boxes are plain text, so you can edit them by hand.
- Link to other posts from the top of the site, such as `/blog/some-post/`. The address is the file's name.
- `topic:` is one of those in `src/lib/topics.ts`. Add a line there for a new one.
- `featured: true` puts a post under "Start here" on the front page.
- Give an update a `summary:` for the lists. If it's longer than about a minute's read, the Now page shows that and a
  link, not the whole text.
- Set `updated: 2027-01-15` on a tutorial when you revise it.

## Everything else

- Projects are in `src/lib/projects.ts`. The first three are on the front page.
- The photo on the front page and About is `src/images/me.jpg`. Keep it square.

## How it gets published

[blog.yml](../.github/workflows/blog.yml) checks and builds the site on pull
requests, and publishes it to GitHub Pages from `main`. It takes the address
from the repository's Pages settings, so a custom domain needs no code change.
