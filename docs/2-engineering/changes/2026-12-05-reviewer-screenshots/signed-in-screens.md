---
title: Signed-in screens and the capture rung
status: proposed
date: 2026-12-06
related: [proposal.md, delta.md, tasks.md]
style: direction
---

# Signed-in screens and the capture rung

RS-T17. Nothing here is built. The founder decides first (Q6 of the proposal).

## Bottom line

The capture rung shows a screen as signed in only when the app asks the API who the user is. It does not show a screen
as signed in when the app looks for a token in the browser. The rung sends no credentials and keeps no browser state,
so a guard that reads the browser sends the browser to the sign-in page, and the picture shows that page.

I propose two changes, in this order: a rule for the apps, then a prepared session for the rung. The first costs
nothing in the rung.

## What I ran

I ran `web-screens.sh` of `midgard-react` at `origin/main` (the RS-T08 rung) with the real browser. The fixture is a
build of one page for "Example Studio", written for this note, with a router of the kind the realm's apps make. The
mock stands in for Prism: it answers 200 to a request with no credentials, and the status of a `Prefer: code=` header
when a view has an answer. The fixture is not committed.

| Address | How the app decides | Picture | Caption |
| --- | --- | --- | --- |
| `/dashboard` | `GET /api/me`; a 401 sends it to `/login` | the signed-in dashboard | none: no redirect |
| `/shared/sample-token` | `GET /api/shared/{token}`; a 200 shows the gallery | the private gallery | none |
| `/shared/sample-token` with the state `gone` | the same; the view's answer is 410 | "link expired" | none |
| `/settings` | a token in `localStorage`; with none, it goes to `/login?next=/settings` | the sign-in page | `address /settings, shown at /login?next=/settings` |
| `/account` | a cookie named `session`; with none, it goes to `/login` | the sign-in page | `address /account, shown at /login` |

The run ended with exit 0 in all five cases: a redirect is a picture with a caption, never a failure.

## What this means

- **Shown as signed in:** a screen whose guard is an API call (a `me` route, or a private link that the API checks).
  The mock answers the call with the success answer, so the screen draws. This also covers a private link, as long as
  the link's secret is only a sample value in the path or query that the API checks.
- **Redirected:** a screen whose guard reads the browser (`localStorage`, `sessionStorage` or a cookie). The rung has
  none of these, so the screen is never photographed. The reviewer compares the sign-in page with the prototype of
  the screen and may report a difference that is no defect. The caption says both paths, so the reviewer can tell,
  but the screen gets no review.
- **Not covered by this run:** a guard on the server. The baked server serves `dist/` and nothing else, so no app of
  the realm has one.

## Proposal

**1. A rule for the apps (no change to the rung).** The web implementer's prompt says: the guard of a screen asks the
API (for example `GET /me`) and never reads a token from the browser to decide whether to show it. The token goes in
a request header, so that the mock's success answer shows the screen. A private link carries its secret in the
address and the API checks it. This covers the two cases that already work, and makes them the rule for new apps.
Cost: one sentence in the prompt and one test of the prompt. The reviewers' prompts need nothing.

**2. A prepared session for the rung (a change to the rung).** For an app that keeps a token in the browser, the rung
writes a fixed sample session before it loads a view, and nothing else. The names come from the realm's template, not
from the leaf: `localStorage` key `session` with the value `sample`, and the cookie `session=sample` on the app's
origin. The rung never reads them from the leaf, so §9.5 ("It MUST NOT read a setting from the leaf's packages")
holds. The template's auth module reads and writes only these names. The delta gets one added sentence; the sample
value is data, and the mock accepts any value.
Cost: a few lines in `lib/screens.mjs` (`context.addInitScript` and `context.addCookies`), one case in `checks_test.go`
with the fixture above, and the template's module. Option 1 alone is enough if the founder prefers no change to the
rung.

**Not proposed:** a real sign-in (a form filled by the rung, or a login route of the mock). It would make the rung
depend on the shape of each app's form, and the screens would then show a path that the founder never approved.

**Limit of both:** the pictures show a fake user and sample data, so they say nothing about whether the sign-in itself
works. The product's acceptance tests cover that.

## For the founder to decide

1. Make option 1 a rule of the implementer's prompt? (Proposed: yes.)
2. Add option 2, the prepared session, to the rung? (Proposed: yes, as its own task before UI-T10, size S. If no, a
   screen that reads the browser stays redirected, and the captions say so.)
3. Is a screen behind a guard that reads the browser allowed at all in a product of the realm? (Proposed: no, if the
   answer to 2 is no.)
