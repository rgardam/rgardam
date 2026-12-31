---
title: Splitting Backstage into services that scale on their own
summary: Six backends instead of one, so a code change rebuilds only the images that contain it.
date: 2026-10-12
topic: platforms
---

I've been running [Backstage](https://backstage.io) as separate services
instead of one big backend. With a single backend, a change to any plugin
rebuilds and redeploys everything, and more capacity for one plugin means more
copies of all of them.

The proof of concept now has six backends, a catalog router, the frontend and a
gateway, each with its own image. A code change rebuilds only the images that
contain it, in about 3 seconds each. The software catalog is split into three
parts too, and it still looks like one catalog to whoever is using it.

It's all in
[multi-deployment-backstage](https://github.com/rgardam/multi-deployment-backstage),
with a guide to how each piece works. To try it on your own app, start with
[Run Backstage as multiple services](/blog/run-backstage-as-multiple-services/).
