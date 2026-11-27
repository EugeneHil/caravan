# Caravan — Backend-Driven UI Demo — Design

Date: 2026-11-28
Status: approved (2026-11-28)

## Intent and why

Caravan is a working demo for the team showing how backend-driven UI
(BDUI) works: the backend owns the screen structure and sends it as
JSON, the iOS client renders it generically. The point of the demo is
the wow moment — the UI on the phone changes without rebuilding or
re-releasing the app.

## Goals

- Working vertical slice: local HTTP backend serving screen JSON +
  SwiftUI renderer app.
- Demo scenario: a small marketplace (classifieds) app: feed screen with
  category chips and item cards → item detail screen with a
  "Reveal phone" button. Navigation and actions come from the backend.
- ~10–15 component types and a small action system.
- Live wow demo: an experiment flag on the server changes the feed
  layout; presenter toggles it, user pulls to refresh, screen changes.

## Non-goals

- Production concerns: schema versioning and client compatibility
  matrix, caching, real A/B infrastructure, analytics, screen editor
  studio, server-side rendering.
- Long-term maintainability, CI, extensive tests.

## Constraints

- Runs fully locally on macOS: FastAPI (Python) backend on localhost,
  started with one command; SwiftUI app opened in Xcode, pointed at
  `http://localhost:8000`.
- No database — in-memory seed data.

## Approaches considered

1. **Full UI tree (chosen).** Server sends the complete component
   tree; the client is a generic renderer (type → SwiftUI view).
   Maximum flexibility and the strongest demo of the BDUI essence.
   Costs more client engine code.
2. **Server-picked native templates.** Server sends section list and
   data; client renders fixed native templates. Simpler engine, but
   layout cannot change from the server — weak wow effect.
3. **Hybrid.** Tree layout + native template blocks. Most flexible,
   heaviest engine; template reuse adds nothing to this demo.

Chose 1: the demo is about showing what BDUI is, and the full tree is
the honest representation of it.

## Decisions made

- Project name: **Caravan** (repo: `caravan`; the name evokes screens
  traveling from the backend to the app). Presented as an original
  BDUI demo — no references to any real-world framework.
- Client platform: iOS, SwiftUI (user's pick — the typical deployment
  for BDUI is a native mobile client).
- Approach: full UI tree (user's pick).
- Backend: Python 3 + FastAPI, single small app.
  - `GET /screens/{id}?params` — returns the screen tree (feed,
    item detail).
  - `POST /actions` — receives a client action (e.g. "reveal phone"),
    responds with what to do next (toast / sheet with a tree).
  - `POST /admin/experiment` — toggles the experiment flag for the
    wow moment.
- Schema sketch (final field names up to the builder):
  `Screen { id, title, body: Element }`,
  `Element { type, ...props, style?, onTap? }`,
  `Action { type: navigate | openUrl | toast | sheet | request, ... }`.
- Component set v1: `column`, `row`, `text`, `image`, `button`,
  `spacer`, `divider`, `card` (container with corner radius/shadow),
  `list` (lazy vertical list), `itemCard` (composite card built from
  primitives), `badge`, `searchBar` (decorative, non-editing in v1).
- Actions v1: `navigate` (push screen by id + params), `openUrl`,
  `toast`, `sheet` (bottom sheet with an embedded tree), `request`
  (POST to the backend, backend replies with a toast or sheet — the
  action round-trip is a key talking point).
- Renderer details: recursive SwiftUI renderer; style mapping (font,
  weight, color, paddings, alignment, corner radius); images via
  `AsyncImage` with a placeholder; unknown component type renders a
  visible placeholder block (resilience is also a talking point).
- Navigation: `NavigationStack` with a programmatic path; screens are
  fetched on demand.
- Wow moment: the experiment flag switches feed layout (e.g. promo
  banner appears and cards switch style); toggle via `POST
  /admin/experiment` from a terminal/browser during the presentation.

## What's left to the builder

- Exact JSON schema field names and the SwiftUI module/file structure.
- Seed data (items, images) — use placeholder images (e.g.
  picsum.photos) to avoid asset work.
- README with run instructions and a step-by-step presenter script.
