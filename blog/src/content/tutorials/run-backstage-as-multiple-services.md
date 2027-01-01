---
title: Run Backstage as multiple services
summary: With one Backstage backend, every team waits on the same release. Here’s how to split it, with the hard choices already made.
date: 2026-12-31
topic: platforms
featured: true
testedOn: Backstage 1.58 (a new app), Node 24, Postgres 16, nginx 1.24
---

[Backstage](https://backstage.io) is meant to speed up every team you have. Run it
as one big backend and it ends up slowing them all down together:

- A one-line change to search redeploys the catalog, sign-in and everything else.
- Every plugin ships in the same release, so every team waits on it.
- More capacity for one plugin means more copies of all of them.
- One catalog, in one database, holds everybody’s services.

## Why I had to solve this

A Backstage backend is only a list of plugins, so cutting the list in two is easy.
What comes after that isn’t. The parts have to find each other and trust each
other, and nobody using Backstage should notice. Backstage lets you
do all of it, but how is up to you, and some of the ways it goes wrong don’t look
like errors.

Every team that outgrows one backend would have to work that out again. I’ve worked
it out once, in
[multi-deployment-backstage](https://github.com/rgardam/multi-deployment-backstage),
and this post gives you the answers and the steps.

## What you don’t have to decide

| The question | My answer, and why |
| --- | --- |
| What do you move first? | Search. It only reads from other plugins, so if it breaks, you lose search and nothing else. |
| Where do you cut after that? | Where the load differs. The catalog is read all the time, the scaffolder works in bursts and TechDocs needs Python. Sign-in and the small plugins stay together. |
| Who knows what runs where? | Only the gateway. Move a plugin, and you change one route instead of every backend. |
| How do the backends trust each other? | With the signed tokens that Backstage already has. There’s no shared secret to copy or rotate. |
| Do you need more databases? | No. Each plugin already gets its own on the same server. |
| How do you split the catalog? | By who owns the data, with a small router in front. Do it last, if you need it at all. |

First you’ll move search into a backend of its own. The same steps work for most
other plugins. After that comes the harder part, the catalog.

![The browser talks to a gateway. The gateway sends /api/search/ to a search backend and everything else to the main backend. Search asks for the catalog through the gateway too.](diagram:backstage-split "Everything goes through one gateway, including what the backends ask each other.")

## Before you start

You need a Backstage app on the new backend system, nginx, and a Postgres
server that both backends can reach. If you don't have an app yet, make one
with `npx @backstage/create-app@latest`. All the paths here start from the
app's root folder.

## Give search its own backend

A backend is a small package. Make a folder for it, and borrow the lint
settings from the one you have:

```sh
mkdir -p packages/backend-search/src
cp packages/backend/.eslintrc.js packages/backend-search/
```

Add `packages/backend-search/src/index.ts`, with only the search plugins in it:

```ts
import { createBackend } from '@backstage/backend-defaults';

const backend = createBackend();

backend.add(import('@backstage/plugin-search-backend'));
backend.add(import('@backstage/plugin-search-backend-module-pg'));
backend.add(import('@backstage/plugin-search-backend-module-catalog'));
backend.add(import('@backstage/plugin-search-backend-module-techdocs'));

backend.start();
```

Then add `packages/backend-search/package.json`. Copy the version numbers from
`packages/backend/package.json`, so that both backends run the same release:

```json
{
  "name": "backend-search",
  "version": "0.0.0",
  "main": "dist/index.cjs.js",
  "types": "src/index.ts",
  "private": true,
  "backstage": {
    "role": "backend"
  },
  "scripts": {
    "start": "backstage-cli package start",
    "build": "backstage-cli package build",
    "lint": "backstage-cli package lint",
    "test": "backstage-cli package test"
  },
  "dependencies": {
    "@backstage/backend-defaults": "^0.20.0",
    "@backstage/plugin-search-backend": "^2.1.10",
    "@backstage/plugin-search-backend-module-catalog": "^0.3.22",
    "@backstage/plugin-search-backend-module-pg": "^0.5.62",
    "@backstage/plugin-search-backend-module-techdocs": "^0.4.21",
    "pg": "^8.11.3"
  },
  "devDependencies": {
    "@backstage/cli": "^0.37.0"
  },
  "files": ["dist"]
}
```

Now take search out of the main backend. Delete the same four `backend.add`
lines from `packages/backend/src/index.ts`, and the `plugin-search-backend`
packages from its `package.json`. Then install:

```sh
yarn install
```

## Put a gateway in front

Nobody using Backstage should notice the split, so the browser should still see one
address. Save this as `gateway.conf`:

```nginx
events {}

http {
  server {
    listen 8080;

    location /api/search/ {
      proxy_pass http://127.0.0.1:7008;
    }

    location / {
      proxy_pass http://127.0.0.1:7007;
      proxy_http_version 1.1;
      proxy_set_header Upgrade $http_upgrade;
      proxy_set_header Connection $http_connection;
    }
  }
}
```

Search goes to port 7008, and everything else goes to the main backend on
7007. This file is now the only place that knows which plugin runs
where, and that’s what keeps the next split small.

## Tell the backends where to find each other

This is the step that’s easy to miss. By default, a backend expects every plugin to
be in the same process. Search reads the catalog to build its index,
so on its own it asks itself for the catalog and fails:

```text
Collating documents for software-catalog failed: ResponseError: Request failed with 404 Not Found
```

The fix is to send every call between plugins through the gateway. Save this
as `app-config.split.yaml`, with your own database details:

```yaml
backend:
  baseUrl: http://localhost:8080
  database:
    client: pg
    connection:
      host: localhost
      port: 5432
      user: backstage
      password: backstage

discovery:
  endpoints:
    - target: http://localhost:8080/api/{{pluginId}}
      plugins: ['*']

search:
  collators:
    catalog:
      schedule:
        initialDelay: { seconds: 15 }
        frequency: { minutes: 10 }
        timeout: { minutes: 15 }
```

The `discovery` part is the same for both backends, and it never says which
one has which plugin. When you move another plugin, you change the gateway and
leave this alone.

The `search` part avoids a trap I fell into. Search builds its first index
three seconds after it starts. In a service of its own it can be ready before
the catalog has loaded anything, and then it finds nothing and waits ten
minutes to try again. Fifteen seconds was enough here.

## Start it

Use four terminals, or whatever you use to run several things at once:

```sh
sudo nginx -c "$PWD/gateway.conf" -g 'daemon off;'
```

```sh
yarn workspace backend start \
  --config ../../app-config.yaml --config ../../app-config.split.yaml
```

```sh
APP_CONFIG_backend_listen_port=7008 yarn workspace backend-search start \
  --config ../../app-config.yaml --config ../../app-config.split.yaml
```

```sh
yarn workspace app start \
  --config ../../app-config.yaml --config ../../app-config.split.yaml
```

Backstage reads `APP_CONFIG_` variables as settings, so the third command
gives search its own port.

## Check that it works

Wait about 20 seconds for the index. Then sign in as a guest and search, all
through the gateway:

```sh
TOKEN=$(curl -s -X POST localhost:8080/api/auth/guest/refresh |
  node -pe 'JSON.parse(require("fs").readFileSync(0)).backstageIdentity.token')

curl -s -H "Authorization: Bearer $TOKEN" \
  'localhost:8080/api/search/query?term=example' |
  node -pe 'JSON.parse(require("fs").readFileSync(0)).results
    .map(r => r.document.title).join("\n")'
```

With the example data from a new app, you get:

```text
example-grpc-api
example-website
Example Node.js Template
examples
```

The main backend issued that token. The search backend checked it, and had
already read the catalog over HTTP to build its index. It's the same in the
browser, at `http://localhost:3000/search`:

![Backstage’s search page with four results for “example”: an API, a website, a template and a system.](../../images/backstage/search.png "Nothing in the interface shows that search runs somewhere else.")

Now stop the search backend and try again. Search answers 502, and the catalog
still answers 200. Before the split, one crash could have taken both.

### Why there's no shared secret

Each plugin signs its calls with a key of its own and publishes the public
half. The receiver fetches that public key through the same discovery setting,
so the gateway takes care of trust as well. You have no secret to copy between
services or to rotate.

## Run two copies of search

Start a second search backend on port 7010, the same way as the first. Then
give nginx both, by adding this inside `http`:

```nginx
upstream search {
  server 127.0.0.1:7008;
  server 127.0.0.1:7010;
}
```

Change the search location to `proxy_pass http://search;` and restart nginx.
When I sent 20 searches, each copy answered 10. You don’t have to choose which copy
builds the index either. Both use the same database, and Backstage’s scheduler takes
a lock there, so only one of them does.

## Settle these before you split more

Search is the easy one. These are the things that caught me out, or would have, with
the other plugins:

- **Events stop at the process.** If your plugins send each other events, add
  the events backend to one service, and set `events.useEventBus: always`
  everywhere. The default gives up for good when the event service isn't up
  yet.
- **Database connections add up.** Every plugin in every copy keeps its own
  pool. I cap each pool at five connections and add copies instead.
- **TechDocs writes to its local disk by default.** Build the docs in CI and
  keep them in object storage before you run a second copy.
- **The gateway is now in every call.** Run more than one of it in production.

If one backend builds quickly and copes with the load, keep it. Splitting pays
off when plugins change at different speeds, or when one needs far more
capacity than the rest.

## Then split the catalog

My own setup has six backends: core, catalog, scaffolder, search, TechDocs and
a scorecards plugin I wrote. Each one has its own image, so a code change rebuilds
only the images that contain it, in about 3 seconds each.

The catalog was the hard one, because it’s the part that grows. More copies help with
reading, but every copy still works on the same database, with every team’s services
in it. So I split the data as well: people and teams in one part, one team’s
namespace in another, and everything else in a third. Each part is the same image
with its own settings and its own database.

![The gateway sends /api/catalog/ to a catalog router, which asks up to three catalogs: people, payments and everything else.](diagram:backstage-catalog "Three catalogs that still look like one.")

I ruled out the simpler options first:

- **Let nginx pick the part.** It can, if the request names one. But most requests
  carry a filter such as `kind=component`, and nginx doesn’t understand those, and
  it can’t merge two answers into one unless you script it. That logic is much easier
  to test as ordinary code.
- **Split by kind only**, with components here and APIs there. Nearly every request
  would go to one place, but kinds don’t match who owns what, and most links between
  entities would cross from one part to another.
- **Keep a full copy for reading.** That puts all the data back in one place, which is
  what I was trying to get away from.

So there’s a small router. It reads each request, works out which parts could hold the
answer, asks only those, and merges and sorts what comes back. Search, TechDocs and
the scaffolder run on top of it unchanged.

It has one real cost. An entity doesn’t show links that were declared in another part.
A service still shows the team that owns it, and the team’s page still counts what it
owns, but the team’s relations graph leaves that service out.

## Use it

If you have a Backstage already, take the steps above, one plugin at a time. To see
all of it running first, clone
[multi-deployment-backstage](https://github.com/rgardam/multi-deployment-backstage)
and run `task build` and `task up`. The Dockerfiles, the full gateway and the router
are in there, with
[a guide to each piece](https://github.com/rgardam/multi-deployment-backstage/blob/main/docs/GUIDE.md).
