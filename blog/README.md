# Blog

Every post is a Markdown file. Push it to `main` and the site updates itself.

| Kind     | For                                   | Folder                  |
| -------- | ------------------------------------- | ----------------------- |
| Now      | A short update on what I'm working on | `src/content/now`       |
| Tutorial | Something others can follow           | `src/content/tutorials` |

The newest update is shown in full at the top of the front page.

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

- `draft: true` keeps a post off the site. It still shows in `npm run dev`, and
  anyone can read it in this repository, because the repository is public.
- Put images in `src/images/` and link them as `![What it shows](../../images/image.png "Caption")`.
- A diagram is two SVG files in `src/diagrams/`: `name.svg` and, for phones, `name-small.svg`. Link it as
  `![What it shows](diagram:name "Caption")`. The boxes are plain text, so you can edit them by hand.
- Link to other posts from the top of the site, such as `/tutorials/some-post/`.
- A longer update can have a `summary:`. The front page then shows that and a link, not the whole text.
- Set `updated: 2027-01-15` on a tutorial when you revise it.

## How it gets published

[blog.yml](../.github/workflows/blog.yml) checks and builds the site on pull
requests, and publishes it to GitHub Pages from `main`. It takes the address
from the repository's Pages settings, so a custom domain needs no code change.
