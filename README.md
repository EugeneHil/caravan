# Caravan

A backend-driven UI demo in two small halves: a **FastAPI backend** that composes
every screen as a JSON tree of components, and an **iOS (SwiftUI) app** that
renders whatever arrives — with no screen layouts baked into the app.

The point Caravan makes: the backend owns the UI. Change the JSON the server
sends and the app's screens change on the next fetch — no rebuild, no app-store
release.

```
backend (FastAPI)                    iOS app
┌─────────────────────┐   JSON    ┌────────────────────────┐
│ screen tree builder │ ────────► │ CaravanEngine          │
│ components + actions│           │  decode (lenient)      │
│                     │ ◄──────── │  render (generic)      │
│  answers actions    │  actions  │  dispatch actions      │
└─────────────────────┘           └────────────────────────┘
```

## iOS preview

![Caravan's Guardian Graphite palette on the marketplace feed and listing detail](docs/caravan-guardian-graphite.png)

Illustrated preview of the server-driven feed and listing detail in the Guardian
Graphite theme.

## Quick start

**Backend** (Python 3.10+):

```bash
cd backend
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/uvicorn app.main:app --port 8000
```

**iOS app** (Xcode, iOS 16+ simulator):

1. `open ios/Caravan.xcodeproj`
2. Pick an iPhone simulator, Run. The backend must be running first —
   the app talks to `http://127.0.0.1:8000`.

For a physical iPhone, pass a reachable HTTPS backend URL to
`AppState(baseURL:)` in `CaravanApp.swift`. The simulator default
(`127.0.0.1`) points back to the iPhone when running on the device.
For local development, bind Uvicorn to the backend computer's LAN address
with `--host <LAN-IP>` and allow connections to that port. For plain HTTP
on a trusted LAN, configure local networking in the app's Info.plist and
grant local network access when prompted.

## Demo script for the presenter

1. Show the feed: search bar, category chips, item cards — every pixel
   of this layout came from `GET /screens/feed` as JSON.
2. Tap a card: the navigation action came from the server (`onTap` in the
   JSON), the app merely performs it.
3. On the item screen tap **Reveal phone**: the app POSTs the action to
   `/actions`, and the *backend answers with UI* — a sheet containing the
   phone number and a call button.
4. From a terminal, flip the experiment flag:

   ```bash
   curl -X POST localhost:8000/admin/experiment \
        -H 'Content-Type: application/json' -d '{"enabled": true}'
   ```

5. Pull to refresh in the app: a promo banner appears and every card is
   now a compact row — a completely different layout, built by the same
   renderer from different JSON. **The app was not rebuilt.**
6. Flip it back: `... -d '{"enabled": false}'`, pull to refresh again.

## Schema reference

Components (the `type` field of a tree node):

| Component   | Renders as                                                        |
|-------------|-------------------------------------------------------------------|
| `column`    | Vertical stack (`VStack`)                                         |
| `row`       | Horizontal stack (`HStack`)                                       |
| `list`      | Lazy vertical stack                                               |
| `text`      | Styled text (`style.font`, `weight`, `color`, `size`)             |
| `image`     | Remote image with placeholder (`imageUrl`, sized via `style`)     |
| `button`    | Rounded filled button, `onTap` action                             |
| `spacer`    | Flexible space                                                    |
| `divider`   | Separator line                                                    |
| `card`      | Rounded container, `style.background` (`card`, `accentSoft`)      |
| `badge`     | Small accent-tinted capsule                                       |
| `itemCard`  | Composite listing card (image, title, price, subtitle, badge)     |
| `searchBar` | Decorative search field look                                      |

Unknown `type` values render a visible placeholder instead of crashing —
new components degrade gracefully on old clients.

Actions (the `type` field of `onTap`):

| Action     | Client behavior                                                  |
|------------|------------------------------------------------------------------|
| `navigate` | Push the screen `screen` with `params` (fetched fresh from GET)  |
| `openUrl`  | Open `url` (`https:`, `tel:`, ...)                               |
| `toast`    | Show `text` as a transient toast                                 |
| `sheet`    | Present `body` (a component tree) as a bottom sheet              |
| `request`  | POST `payload` to `/actions`; the response is the next action    |

## Project layout

```
backend/                 FastAPI app, in-memory seed data, pytest tests
  app/screens.py         screen tree builders (feed, item)
  app/actions.py         action handlers (reveal phone → sheet)
  app/experiments.py     the "change UI without a release" flag
ios/
  Package.swift          CaravanEngine: models, renderer, API client (swift test)
  Sources/CaravanEngine/ the generic engine — no screen knowledge
  Caravan.xcodeproj      the iOS app target (uses CaravanEngine as a local package)
  App/                   app layer: navigation, toasts, sheets
docs/superpowers/        design doc and implementation plan
```

## Extending

Add a component: emit its dict in a backend builder, then add one `case` to
`ElementView` in `ios/Sources/CaravanEngine/Rendering.swift` mapping it to a
SwiftUI view. Nothing else changes — and clients that have not been updated
yet simply show the placeholder.

## Tests

```bash
cd backend && .venv/bin/python -m pytest -q
cd ios && swift test
```
