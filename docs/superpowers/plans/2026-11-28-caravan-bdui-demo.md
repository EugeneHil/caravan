# Caravan BDUI Demo Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A working BDUI demo named Caravan: a FastAPI backend that serves screens as JSON component trees and a SwiftUI iOS app with a generic renderer, including an experiment toggle that changes the UI without an app rebuild.

**Architecture:** Backend builds screen trees as plain dicts (in-memory seed data). iOS app is a Swift package (`.swiftpm`-style `iOSApplication` product) split into a `CaravanEngine` library (Codable models, recursive renderer, API client) and an `AppModule` app target (navigation, toasts, sheets). The engine decodes leniently: unknown types/fields render placeholders instead of failing.

**Tech Stack:** Python 3.9+, FastAPI, uvicorn, pytest; Swift 5.9, SwiftUI (no third-party packages on either side).

**Spec:** `docs/superpowers/specs/2026-11-28-bdui-demo-design.md`

## Global Constraints

- All repo content in English: code, comments, docs, commit messages, app copy.
- No mentions of Avito, Beduin, or any other real-world framework anywhere in the repo.
- Backend deps exactly: `fastapi`, `uvicorn[standard]`, `httpx`, `pytest`. No database.
- Backend runs on `http://127.0.0.1:8000`; iOS engine target must also build on macOS 13 so `swift test` works from CLI.
- iOS: SwiftUI only, no third-party packages, iOS 16+ (NavigationStack).
- Images come from `https://picsum.photos/seed/<name>/400/300` — no bundled assets.
- Repo root is the workspace root; git repo initialized in Task 1.

## Review Focus

1. Plain-HTTP ATS: the app talks `http://127.0.0.1:8000`. Expect it to load on the simulator; if ATS blocks loopback, the README must document the `NSAllowsLocalNetworking` fix. (Pinned: Task 7 verification step.)
2. Unknown `"type"` in element JSON must render a visible placeholder, never crash. (Pinned: Task 5 test.)
3. Missing optional fields (no `style`, no `subtitle`, no `badge`, nil `onTap`) must render sensible defaults. (Pinned: Task 5 tests.)
4. Backend unreachable → app shows an error state with Retry, not an infinite spinner. (Pinned: Task 7 manual step.)
5. Experiment toggle affects only the next fetch; client needs no rebuild. (Pinned: Task 2 test + Task 8 manual step.)

---

### Task 1: Backend skeleton — seed data, feed screen, health route

**Files:**
- Create: `.gitignore`, `backend/requirements.txt`, `backend/pytest.ini`, `backend/app/__init__.py`, `backend/app/data.py`, `backend/app/screens.py`, `backend/app/main.py`, `backend/tests/__init__.py`, `backend/tests/conftest.py`, `backend/tests/test_feed.py`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `app.data`: `ITEMS: list[dict]` (keys: `id` "1".."8", `title`, `subtitle`, `price`, `category` in `CATEGORIES`, `description`, `image`, `phone`, optional `badge`), `CATEGORIES: list[str]` = `["electronics", "home", "outdoors"]`.
  - `app.screens`: `build_feed_screen(category: str | None, experiment: bool = False) -> dict` → `{"id": "feed", "title": "Caravan", "body": {...}}`.
  - `app.main`: `app` (FastAPI) with `GET /health -> {"status": "ok"}`, `GET /screens/feed?category=`; `reset_state()` for tests.

`pytest.ini`: `[pytest]` + `pythonpath = .`. `.gitignore`: `.venv/`, `__pycache__/`, `.DS_Store`, `.build/`, `xcuserdata/`, `*.xcodeproj` is not used (no such dir).

- [ ] **Step 1: Scaffold + venv + failing tests**

Create the files above; `main.py` and `screens.py` as stubs raising `NotImplementedError` in builders (routes can exist returning 500). Then:

```bash
cd backend && python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
```

`requirements.txt`: `fastapi>=0.110`, `uvicorn[standard]>=0.29`, `httpx>=0.27`, `pytest>=8`.

`conftest.py`:

```python
import pytest
from fastapi.testclient import TestClient
from app.main import app, reset_state

@pytest.fixture
def client():
    reset_state()
    return TestClient(app)
```

`test_feed.py`:

```python
def test_health(client):
    assert client.get("/health").json() == {"status": "ok"}

def test_feed_structure(client):
    screen = client.get("/screens/feed").json()
    assert screen["id"] == "feed" and screen["title"] == "Caravan"
    assert screen["body"]["type"] == "column"
    types = [c["type"] for c in screen["body"]["children"]]
    assert types.count("searchBar") == 1
    assert types.count("itemCard") >= 5

def test_feed_category_filter(client):
    screen = client.get("/screens/feed", params={"category": "electronics"}).json()
    cards = [c for c in screen["body"]["children"] if c["type"] == "itemCard"]
    assert cards and all(c["category"] == "electronics" for c in cards)

def test_unknown_category_is_404(client):
    assert client.get("/screens/feed", params={"category": "nope"}).status_code == 404
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd backend && .venv/bin/python -m pytest -q`
Expected: FAIL (NotImplementedError / missing route).

- [ ] **Step 3: Implement**

- `data.py`: 8 items with English marketplace copy; `image` = picsum seed URL per item; `phone` = `"+15550100" + id.zfill(2)` (e.g. id `"3"` → `"+1555010003"`).
- `screens.py`: `build_feed_screen` — body `column` (spacing 12, padding 16): `searchBar` (placeholder "Search Caravan"), one `row` of `button` chips (label = category, `onTap`: `{"type": "navigate", "screen": "feed", "params": {"category": <cat>}}`), then one `itemCard` per matching item (`itemCard` dict keys: `type`, `id`, `image`, `title`, `price`, `subtitle`, `badge?`, `category`, `onTap`: navigate to `item` with `{"id": item["id"]}`). Unknown category → `KeyError` (route maps to 404). `experiment` param unused here (Task 2).
- `main.py`: routes per Interfaces; category validation raises `HTTPException(404)`; `reset_state()` clears the experiment flag (flag storage lands in Task 2 — for now a module-level `False`).

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd backend && .venv/bin/python -m pytest -q`
Expected: PASS (4 tests).

- [ ] **Step 5: Commit**

```bash
git init && git add .gitignore backend docs
git commit -m "feat(backend): feed screen served as a JSON component tree"
```

---

### Task 2: Experiment flag — server-side layout change (the wow moment)

**Files:**
- Create: `backend/app/experiments.py`, `backend/tests/test_experiment.py`
- Modify: `backend/app/screens.py`, `backend/app/main.py`

**Interfaces:**
- Consumes: `build_feed_screen`, `ITEMS` (Task 1).
- Produces: `app.experiments`: `enabled() -> bool`, `set_enabled(value: bool) -> bool` (covered by `reset_state()`); routes `GET /admin/experiment -> {"enabled": bool}`, `POST /admin/experiment {"enabled": bool} -> {"enabled": bool}`.

When enabled, `build_feed_screen` prepends a promo banner and rebuilds item cards from primitives — the client renderer needs no new features (this is the demo's key point):

- Banner first child: `card` (background `"accentSoft"`) containing `column`: `badge` ("Experiment"), `text` ("Caravan Pro day: free delivery on everything today!", font `"headline"`).
- Every item card becomes a `card` containing `row` (spacing 12) of primitives: `image` (height 96, width 96 via style, cornerRadius 10), `column`: `text` title (font `"body"`, weight `"bold"`), `text` price (color `"accent"`, weight `"bold"`), `text` subtitle (color `"secondary"`, font `"caption"`). `onTap` unchanged (navigate to `item`).

- [ ] **Step 1: Write failing tests** — `test_experiment.py`:

```python
def test_feed_has_no_banner_by_default(client):
    screen = client.get("/screens/feed").json()
    assert "Experiment" not in str(screen["body"])

def test_experiment_changes_layout(client):
    assert client.post("/admin/experiment", json={"enabled": True}).json() == {"enabled": True}
    body = client.get("/screens/feed").json()["body"]
    assert any(c["type"] == "card" and "Experiment" in str(c) for c in body["children"])
    assert any(c["type"] == "row" for c in body["children"])   # compact primitive cards

def test_get_experiment_state(client):
    assert client.get("/admin/experiment").json() == {"enabled": False}
```

- [ ] **Step 2: Run** `cd backend && .venv/bin/python -m pytest tests/test_experiment.py -q` — Expected: FAIL.
- [ ] **Step 3: Implement** `experiments.py` flag, feed branch, two admin routes.
- [ ] **Step 4: Run full suite** `cd backend && .venv/bin/python -m pytest -q` — Expected: PASS (7 tests).
- [ ] **Step 5: Commit** — `git add backend && git commit -m "feat(backend): experiment flag rebuilds feed layout server-side"`

---

### Task 3: Item detail screen

**Files:**
- Modify: `backend/app/screens.py`, `backend/app/main.py`
- Create: `backend/tests/test_item.py`

**Interfaces:**
- Consumes: `ITEMS` (Task 1).
- Produces: `build_item_screen(item_id: str) -> dict` (`KeyError` on unknown id); route `GET /screens/item?id=<id>` (missing `id` → FastAPI 422).

Screen layout (`id: "item"`, `title` = item title), body `column` (padding 0):
1. `image` (item image, height 220, cornerRadius 0)
2. `card`: `row`: `column` [`text` title font `"headline"`, `text` subtitle color `"secondary"` font `"caption"`], spacer, `text` price font `"title"`, weight `"bold"`, color `"accent"`
3. `divider`
4. `card`: `column` [`text` "Description" font `"headline"`, `text` description color `"secondary"` font `"body"`]
5. optional `badge` when item has one
6. `button` "Reveal phone" (`onTap`: `{"type": "request", "payload": {"kind": "reveal_phone", "itemId": id}}`)

- [ ] **Step 1: Write failing tests** — `test_item.py`:

```python
def test_item_screen_content(client):
    screen = client.get("/screens/item", params={"id": "3"}).json()
    assert screen["id"] == "item" and screen["title"] == ITEMS[2]["title"]
    assert "reveal_phone" in str(screen["body"])

def test_item_has_request_button(client):
    screen = client.get("/screens/item", params={"id": "3"}).json()
    buttons = [c for c in screen["body"]["children"] if c["type"] == "button"]
    assert any(b["onTap"]["type"] == "request" for b in buttons)

def test_unknown_item_is_404(client):
    assert client.get("/screens/item", params={"id": "999"}).status_code == 404
```

(`from app.data import ITEMS` at top of the test file.)

- [ ] **Step 2: Run** `cd backend && .venv/bin/python -m pytest tests/test_item.py -q` — Expected: FAIL.
- [ ] **Step 3: Implement** builder + route (query param `id`, `HTTPException(404)` on unknown).
- [ ] **Step 4: Run full suite** — Expected: PASS (10 tests).
- [ ] **Step 5: Commit** — `git commit -m "feat(backend): item detail screen with reveal-phone action"`

---

### Task 4: Action round-trip — POST /actions

**Files:**
- Create: `backend/app/actions.py`, `backend/tests/test_actions.py`
- Modify: `backend/app/main.py`

**Interfaces:**
- Consumes: `ITEMS` (Task 1).
- Produces: `app.actions`: `handle_action(payload: dict) -> dict` (`ValueError` unknown kind, `KeyError` unknown item); route `POST /actions` (400 on `ValueError`, 404 on `KeyError`).

Behavior for `{"kind": "reveal_phone", "itemId": "3"}` → sheet action:

```python
{"type": "sheet", "body": {"type": "column", "style": {"padding": 20, "spacing": 12},
  "children": [
    {"type": "text", "text": "Seller phone", "style": {"font": "headline"}},
    {"type": "text", "text": <phone>, "style": {"weight": "bold", "size": 22}},
    {"type": "button", "label": "Call seller",
     "onTap": {"type": "openUrl", "url": "tel:" + phone}}]}}
```

- [ ] **Step 1: Write failing tests** — `test_actions.py`:

```python
def test_reveal_phone_returns_sheet(client):
    phone = ITEMS[2]["phone"]
    res = client.post("/actions", json={"kind": "reveal_phone", "itemId": "3"})
    assert res.status_code == 200
    action = res.json()
    assert action["type"] == "sheet" and phone in str(action["body"])
    assert any(c["type"] == "button" and c["onTap"]["url"].startswith("tel:")
               for c in action["body"]["children"])

def test_unknown_item_404(client):
    assert client.post("/actions", json={"kind": "reveal_phone", "itemId": "999"}).status_code == 404

def test_unknown_kind_400(client):
    assert client.post("/actions", json={"kind": "nope"}).status_code == 400
```

- [ ] **Step 2: Run** `cd backend && .venv/bin/python -m pytest tests/test_actions.py -q` — Expected: FAIL.
- [ ] **Step 3: Implement** `handle_action` + route.
- [ ] **Step 4: Run full suite** — Expected: PASS (13 tests).
- [ ] **Step 5: Commit** — `git commit -m "feat(backend): action endpoint answers client actions with UI"`

---

### Task 5: iOS engine — models and lenient decoding

**Files:**
- Create: `ios/Package.swift`, `ios/Sources/CaravanEngine/Models.swift`, `ios/Tests/CaravanEngineTests/DecodingTests.swift`

**Interfaces:**
- Consumes: the JSON shapes from Tasks 1–4.
- Produces (all in `CaravanEngine`):
  - `struct CaravanStyle: Codable, Equatable` — `font: String?` (`title|headline|body|caption`), `weight: String?` (`regular|bold`), `color: String?` (`primary|secondary|accent`), `size: Double?`, `padding: Double?`, `spacing: Double?`, `alignment: String?` (`leading|center|trailing`), `cornerRadius: Double?`, `background: String?` (`card|accentSoft`), `height: Double?`, `width: Double?`.
  - `struct CaravanAction: Codable, Equatable` — `type: String` (`navigate|openUrl|toast|sheet|request`), `screen: String?`, `params: [String: String]?`, `url: String?`, `text: String?`, `body: CaravanElement?`, `payload: [String: String]?`.
  - `struct CaravanElement: Codable, Equatable` — `type: String`, `id: String?`, `text: String?`, `label: String?`, `placeholder: String?`, `imageUrl: String?`, `title: String?`, `subtitle: String?`, `price: String?`, `badge: String?`, `children: [CaravanElement]?`, `style: CaravanStyle?`, `onTap: CaravanAction?`. Decoding never throws on unknown `type` or missing optionals (all fields decoded with `decodeIfPresent` semantics; `type` has a default of `"unknown"` via custom `init(from:)`).
  - `struct CaravanScreen: Codable, Equatable` — `id: String`, `title: String`, `body: CaravanElement`.
- `Package.swift`: tools 5.9; platforms `[.iOS(.v16), .macOS(.v13)]`; library `CaravanEngine` + test target `CaravanEngineTests`.

If `swift test` fails because of the later `iOSApplication` product on macOS (Task 7), the fallback is splitting the engine into its own local package — decide only if that failure actually appears.

- [ ] **Step 1: Write failing tests** — `DecodingTests.swift`:

```swift
import XCTest
@testable import CaravanEngine

final class DecodingTests: XCTestCase {
    let json = """
    {"id":"feed","title":"Caravan","body":{"type":"column","style":{"padding":16,"spacing":12},
     "children":[
       {"type":"searchBar","placeholder":"Search"},
       {"type":"mysteryBox","color":"purple"},
       {"type":"itemCard","id":"3","imageUrl":"https://x/3.jpg","title":"Old guitar",
        "price":"$120","subtitle":"Downtown","badge":"New","category":"outdoors",
        "onTap":{"type":"navigate","screen":"item","params":{"id":"3"}}}]}}
    """

    func testDecodesScreenTree() throws {
        let screen = try JSONDecoder().decode(CaravanScreen.self, from: Data(json.utf8))
        XCTAssertEqual(screen.body.children?.count, 3)
        let card = screen.body.children![2]
        XCTAssertEqual(card.title, "Old guitar")
        XCTAssertEqual(card.onTap?.params?["id"], "3")
        XCTAssertEqual(screen.body.style?.padding, 16)
    }

    func testUnknownTypeStillDecodes() throws {
        let screen = try JSONDecoder().decode(CaravanScreen.self, from: Data(json.utf8))
        XCTAssertEqual(screen.body.children![1].type, "mysteryBox")
    }

    func testElementWithoutOptionalsDecodes() throws {
        let el = try JSONDecoder().decode(CaravanElement.self, from: Data(#"{"type":"divider"}"#.utf8))
        XCTAssertNil(el.style)
    }

    func testAllActionTypesDecode() throws {
        let cases = """
        [{"type":"navigate","screen":"item","params":{"id":"1"}},
         {"type":"openUrl","url":"https://example.com"},
         {"type":"toast","text":"Done"},
         {"type":"sheet","body":{"type":"text","text":"Hi"}},
         {"type":"request","payload":{"kind":"reveal_phone","itemId":"1"}}]
        """
        let actions = try JSONDecoder().decode([CaravanAction].self, from: Data(cases.utf8))
        XCTAssertEqual(actions.map(\\.type), ["navigate", "openUrl", "toast", "sheet", "request"])
    }
}
```

- [ ] **Step 2: Run** `cd ios && swift test 2>&1 | tail -20` — Expected: FAIL (types not defined).
- [ ] **Step 3: Implement** `Models.swift` per Interfaces (lenient `init(from:)` on `CaravanElement`).
- [ ] **Step 4: Run** `cd ios && swift test` — Expected: PASS (4 tests).
- [ ] **Step 5: Commit** — `git add ios && git commit -m "feat(engine): lenient Codable models for screen trees and actions"`

---

### Task 6: iOS engine — renderer, style mapping, API client

**Files:**
- Create: `ios/Sources/CaravanEngine/Rendering.swift`, `ios/Sources/CaravanEngine/APIClient.swift`
- Create: `ios/Tests/CaravanEngineTests/RenderingAndClientTests.swift`

**Interfaces:**
- Consumes: models (Task 5).
- Produces:
  - `func mapFont(_ style: CaravanStyle?) -> Font` — `title→.title`, `headline→.headline`, `caption→.caption`, default `.body`; `weight == "bold"` appends `.bold()`.
  - `func mapColor(_ name: String?) -> Color` — `secondary→.secondary`, `accent→CaravanTheme.accent`, default `.primary`.
  - `func mapBackground(_ name: String?) -> Color` — `card→Color(uiColor: .secondarySystemBackground)` is UIKit — use `.gray.opacity(0.12)` for `card`, `CaravanTheme.accent.opacity(0.15)` for `accentSoft`, default `.clear`.
  - `enum CaravanTheme { static let accent: Color = .orange }`
  - `struct ElementView: View { init(_ element: CaravanElement, handler: ActionHandling) }` — recursive; mapping: `column→VStack(alignment:spacing:)`, `row→HStack(spacing:)`, `list→LazyVStack`, `text→Text`, `image→AsyncImage` (frame from style height/width, `clipShape(RoundedRectangle(cornerRadius:))`), `button→Button(handler.handle(onTap))` label = label text, white on accent capsule, `spacer→Spacer`, `divider→Divider()`, `card→children VStack padded + background + cornerRadius 12`, `badge→Text` in accent-tinted capsule caption, `itemCard→image(180) + title(.headline) + price(.title3.bold(), accent) + subtitle(.caption, secondary)` all inside a Button when `onTap != nil`, `searchBar→HStack(Image(systemName: "magnifyingglass"), Text(placeholder))` on gray rounded rect, default → placeholder row: `Image(systemName: "exclamationmark.triangle") + Text("Unknown: \\(type)")` in dashed rounded border.
  - `protocol ActionHandling: AnyObject { func handle(_ action: CaravanAction) }`
  - `func screenURL(base: URL, id: String, params: [String: String]) -> URL` — `/screens/{id}` plus percent-encoded query from params.
  - `struct CaravanAPIClient` — `init(baseURL: URL)`; `func screen(_ id: String, params: [String: String] = [:]) async throws -> CaravanScreen` (GET `screenURL`); `func perform(_ action: CaravanAction) async throws -> CaravanAction` (POST `/actions` with `action.payload` as JSON body); errors: `enum CaravanAPIError: Error { case http(Int), decoding, invalidResponse }`.

- [ ] **Step 1: Write failing tests** — `RenderingAndClientTests.swift`:

```swift
func testScreenURLBuildsQuery() {
    let url = screenURL(base: URL(string: "http://127.0.0.1:8000")!, id: "item", params: ["id": "3"])
    XCTAssertEqual(url.absoluteString, "http://127.0.0.1:8000/screens/item?id=3")
}

func testStyleMapping() {
    XCTAssertEqual(mapFont(CaravanStyle(font: "title")), Font.title)
    XCTAssertEqual(mapFont(CaravanStyle(font: "body", weight: "bold")), Font.body.bold())
    XCTAssertEqual(mapFont(nil), Font.body)
}

func testUnknownElementConstructsPlaceholderView() {
    let el = try! JSONDecoder().decode(CaravanElement.self, from: Data(#"{"type":"mysteryBox"}"#.utf8))
    _ = ElementView(el, handler: StubHandler())   // must not crash
}
```

(`StubHandler: ActionHandling` records actions into an array; `CaravanStyle` needs memberwise init — add it explicitly in Task 5 models.)

- [ ] **Step 2: Run** `cd ios && swift test` — Expected: FAIL (symbols missing).
- [ ] **Step 3: Implement** `Rendering.swift` + `APIClient.swift` per Interfaces.
- [ ] **Step 4: Run** `cd ios && swift test` — Expected: PASS (7 engine tests).
- [ ] **Step 5: Commit** — `git commit -m "feat(engine): generic SwiftUI renderer and API client"`

---

### Task 7: iOS app target — navigation, toasts, sheets

**Files:**
- Modify: `ios/Package.swift` (add `iOSApplication` product + `AppModule` executable target depending on `CaravanEngine`)
- Create: `ios/Sources/AppModule/CaravanApp.swift`, `ios/Sources/AppModule/AppState.swift`, `ios/Sources/AppModule/ScreenContainer.swift`

**Interfaces:**
- Consumes: `ElementView`, `ActionHandling`, `CaravanAPIClient`, `CaravanScreen`, `CaravanAction`, models (Tasks 5–6).
- Produces:
  - `struct ScreenRoute: Hashable { let id: String; let params: [String: String] }`
  - `final class AppState: ObservableObject, ActionHandling` — `@Published var path: [ScreenRoute]`, `@Published var toast: String?`, `@Published var sheet: CaravanElement?`; `init(baseURL: URL = URL(string: "http://127.0.0.1:8000")!)`; `func load(_ route: ScreenRoute) async throws -> CaravanScreen`; `func handle(_ action: CaravanAction)` — `navigate` appends `ScreenRoute(action.screen!, action.params ?? [:])`; `toast` sets `toast`; `sheet` sets `sheet = action.body`; `openUrl` calls an injected `openURL: (URL) -> Void` closure; `request` calls `client.perform(action)` then recursively `handle(response)`.
  - `struct ScreenContainer: View` — `init(route: ScreenRoute, state: AppState)`; `.task { load }`, `.refreshable { reload }`; body: `ScrollView { ElementView(screen.body, handler: state) }` with `.navigationTitle(screen.title)`; states: loading `ProgressView`, error `ContentUnavailable`-style column with Retry button (iOS 16: simple VStack + Button, no ContentUnavailableView).
  - `struct CaravanApp: App` — `@StateObject var state = AppState()`; body: `NavigationStack(path: $state.path)` with root `ScreenContainer(route: ScreenRoute(id: "feed", params: [:]), state: state)`, `.navigationDestination(for: ScreenRoute.self) { ScreenContainer(route: $0, state: state) }`, toast overlay (bottom capsule, auto-dismiss after 2 s via task), `.sheet(item:)` wrapping `ElementView(sheetElement)` — sheet item must be `Identifiable` (wrap in `struct SheetPayload: Identifiable { let id = UUID(); let element: CaravanElement }`); `openURL` closure wired from a root `.environment(\\.openURL)`-reading wrapper.

- [ ] **Step 1: Implement** the three files + Package.swift change (`.iOSApplication(name: "Caravan", targets: ["AppModule"], bundleVersion: "1", displayVersion: "1.0", appIcon: nil, deviceCapabilities: [], supportedDeviceFamilies: [.pad, .phone], supportedInterfaceOrientations: [.portrait])`).
- [ ] **Step 2: Verify engine tests still pass on macOS** — `cd ios && swift test` — Expected: PASS (7 tests).
- [ ] **Step 3: Verify the app target builds for iOS Simulator** — `xcodebuild -scheme Caravan -destination 'generic/platform=iOS Simulator' build 2>&1 | tail -5` — Expected: `** BUILD SUCCEEDED **`.
- [ ] **Step 4: Manual smoke run (documented for the reviewer):** start backend (`cd backend && .venv/bin/uvicorn app.main:app --port 8000`), run the app in a simulator, expect the feed to render; stopping the backend and pulling to refresh must show the Retry error state, not a hang.
- [ ] **Step 5: Commit** — `git commit -m "feat(app): Caravan iOS app with navigation, toasts, sheets over the engine"`

---

### Task 8: README, presenter script, end-to-end verification

**Files:**
- Create: `README.md` (repo root)

**Interfaces:**
- Consumes: everything above.
- Produces: the demo entry point.

README sections (all English, no real-world framework mentions):
1. **What is Caravan** — 3 sentences: backend composes screens as JSON trees, iOS app renders them generically, layout changes ship without an app release.
2. **Quick start** — backend venv + `.venv/bin/uvicorn app.main:app --port 8000`; iOS: `open ios/Package.swift` in Xcode, pick a simulator, Run. Note: backend must be running first; if plain HTTP is blocked by ATS on a real device, add `NSAllowsLocalNetworking` (one-liner in the README).
3. **Demo script for the presenter** — numbered steps: show feed → tap a card (server-driven navigation) → "Reveal phone" (server answers with UI) → `curl -X POST localhost:8000/admin/experiment -d '{"enabled": true}'` → pull-to-refresh → banner + compact cards appear with no app rebuild.
4. **Schema reference** — table of components (12) and actions (5) with one-line meanings.
5. **Extending** — how to add a component: builder dict on the backend + one `case` in `ElementView`.

- [ ] **Step 1: Write** `README.md`.
- [ ] **Step 2: Full verification** — `cd backend && .venv/bin/python -m pytest -q` (13 PASS), `cd ios && swift test` (7 PASS), `xcodebuild -scheme Caravan -destination 'generic/platform=iOS Simulator' build` (SUCCEEDED), curl the three endpoints from the demo script and confirm JSON.
- [ ] **Step 3: Commit** — `git commit -m "docs: README with quick start and presenter script"`

---

## Self-review notes

- Spec coverage: 12 components and 5 actions all appear in Task 6 renderer + Task 5 models; experiment wow moment = Task 2 + README script; unknown-type resilience = Task 5 test; error state = Task 7; category chips and feed→item navigation = Tasks 1, 3; action round trip = Task 4.
- Type consistency: `handle(_:)` name matches between `ActionHandling` protocol (Task 6) and `AppState` (Task 7); `screenURL` reused by client (Task 6) and its test; `reset_state` defined Task 1, used by conftest and Task 2 fixture behavior.
- Proportion: implementation steps are signatures + layout specs; bodies are the implementer's job.
