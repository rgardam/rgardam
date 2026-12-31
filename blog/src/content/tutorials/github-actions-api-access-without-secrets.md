---
title: Let GitHub Actions call your API without storing a secret
summary: GitHub signs a short-lived token for every job. Check it in your API, including the one claim that says whose workflow is calling.
date: 2026-12-31
topic: delivery
featured: true
testedOn: Node.js 22, jose 6.3
---

If a workflow needs to call one of your APIs, the usual answer is an API key in
the repository's secrets. Then somebody has to rotate it, and it works for
anyone who gets hold of it.

GitHub can sign a token for the job instead. It expires quickly, it says which
repository and branch it came from, and there is nothing to store. I use this
in [multi-deployment-backstage](https://github.com/rgardam/multi-deployment-backstage)
so that CI can read the software catalog. This is the same idea cut down to one
small Node.js server.

## The mistake to avoid

GitHub signs tokens for **every repository on GitHub** with the same keys, and
a workflow picks its own audience. So a valid signature and the right audience
only prove that *some* workflow asked. Anyone could write that workflow.

What tells you whose it is are the token's claims. The one to check is
`repository_owner_id`, the numeric ID of the account that owns the repository.
Use the ID and not the name: a name can be given up and registered by someone
else.

Look yours up:

```sh
gh api users/YOUR-NAME --jq .id   # orgs/YOUR-ORG for an organisation
```

## Check the token in your API

Install `jose`, which does the cryptography:

```sh
npm init -y
npm install jose
```

Then save this as `server.mjs`:

```js
import { createServer } from 'node:http';
import { createRemoteJWKSet, jwtVerify } from 'jose';

const issuer =
  process.env.OIDC_ISSUER ?? 'https://token.actions.githubusercontent.com';
const audience = 'internal-api';
const allowedOwnerId = process.env.ALLOWED_OWNER_ID;

if (!allowedOwnerId) {
  throw new Error('Set ALLOWED_OWNER_ID: without it, any repository gets in');
}

const keys = createRemoteJWKSet(new URL(`${issuer}/.well-known/jwks`));

async function caller(req) {
  const token = req.headers.authorization?.replace(/^Bearer /, '');
  if (!token) return undefined;
  try {
    const { payload } = await jwtVerify(token, keys, {
      issuer,
      audience,
      algorithms: ['RS256'],
    });
    if (payload.repository_owner_id !== allowedOwnerId) {
      console.warn(`Refused ${payload.sub}: wrong repository_owner_id`);
      return undefined;
    }
    return payload.sub;
  } catch (error) {
    console.warn(`Refused a token: ${error.message}`);
    return undefined;
  }
}

createServer(async (req, res) => {
  const who = await caller(req);
  if (!who) {
    res.writeHead(401).end('Unauthorized\n');
    return;
  }
  if (req.method !== 'GET') {
    res.writeHead(403).end('Read only\n');
    return;
  }
  res.end(`Hello, ${who}\n`);
}).listen(3000);
```

`jwtVerify` checks the signature, the issuer, the audience and the expiry. The
owner check comes after it. The server refuses to start without an owner ID,
because forgetting it would let every repository in.

Reads are the only thing a valid token can do here. CI rarely needs more, and
you can loosen it later for one route at a time.

Start it with your own ID:

```sh
ALLOWED_OWNER_ID=123456 node server.mjs
```

## Ask for the token in the workflow

The job needs the `id-token: write` permission. With it, GitHub gives the job
an address to request a token from:

```yaml
name: Call the internal API

on: workflow_dispatch

permissions:
  id-token: write

jobs:
  call:
    runs-on: ubuntu-latest
    steps:
      - name: Call the API
        env:
          API_URL: https://api.example.com
        run: |
          token=$(curl -sSf \
            -H "Authorization: Bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
            "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=internal-api" | jq -r .value)
          curl -sSf -H "Authorization: Bearer $token" "$API_URL"
```

The audience has to match the one in `server.mjs`. The runner also has to be
able to reach your API, so for something on a private network use a self-hosted
runner inside it.

## Check that it refuses the right things

A check like this is only worth something if it says no. These are the answers
to expect:

| Request                                      | Answer |
| -------------------------------------------- | ------ |
| A read, from a workflow in your repositories | 200    |
| A write, with the same token                 | 403    |
| No token                                     | 401    |
| A token from somebody else's repository      | 401    |
| A token for another audience                 | 401    |
| A forged or expired token                    | 401    |

Each of these was checked by running the server against a stand-in issuer with
its own keys. You can do the same by pointing `OIDC_ISSUER` at one.

## Narrow it down further

Every repository you own gets in with this setup. To allow only one, check
`repository_id` as well:

```sh
gh api repos/YOUR-NAME/YOUR-REPO --jq .id
```

If you run Backstage, the version that plugs into its own auth is in
[ciAccess.ts](https://github.com/rgardam/multi-deployment-backstage/blob/main/packages/backend-catalog/src/ciAccess.ts).
