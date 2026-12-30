# Recipe Book API

A RESTful API for managing personal recipes, ingredient lists, and daily meal plans, built with **Node.js (Express)**, **SQLite (`node:sqlite`)**, and **OpenAPI 3.0 / Swagger UI**.

---

## Project Overview

Home cooks often scatter recipes across bookmarks, notes, and screenshots, making it hard to keep track of exact ingredient quantities or plan meals ahead of time. The **Recipe Book API** solves this problem by offering a clean, self-documented JSON backend for creating, organizing, searching, updating, and deleting recipes, ingredients, and meal plans.

This repository also includes:
- Interactive OpenAPI/Swagger documentation served live at `/api-docs`
- Stage 1 scoping document at [docs/project-proposal.md](docs/project-proposal.md)
- Automated unit/integration tests using Node's built-in test runner

---

## Architecture Diagram

```mermaid
flowchart LR
    Client["Client (Browser / curl / Postman / Swagger UI)"]
    API["API Server (Node.js + Express /api/v1)"]
    DB[("Database (SQLite - recipes.db)")]

    Client -->|"HTTP Request (JSON)"| API
    API -->|"Parameterized SQL"| DB
    DB -->|"Rows"| API
    API -->|"HTTP Response (JSON + Status Code)"| Client
```

```text
+-----------------------------------+       HTTP / JSON       +----------------------------------+       SQL (node:sqlite)       +---------------------------+
|              Client               | ----------------------> |            API Server            | ----------------------------> |         Database          |
| (Swagger UI / Postman / curl/App) | <---------------------- |   Node.js + Express (/api/v1)    | <---------------------------- |  SQLite (data/recipes.db) |
+-----------------------------------+    200/201/400/404/500  +----------------------------------+            Rows               +---------------------------+
```

---

## Directory Structure

```text
recipe-book-api/
├── .github/
│   └── workflows/
│       └── ci-cd.yml         # GitHub Actions CI/CD pipeline configuration
├── docs/
│   ├── openapi.yaml          # Complete OpenAPI 3.0.3 API Contract
│   └── project-proposal.md   # Stage 1 Ideation & Scoping checklist
├── scripts/
│   └── build-check.js        # Syntax & OpenAPI spec validation build script
├── src/
│   ├── db/
│   │   ├── database.js       # SQLite connection, schema init, transaction helper
│   │   └── seed.js           # Idempotent sample recipes & meal plans seeder
│   ├── routes/
│   │   ├── recipes.js        # CRUD routes for /api/v1/recipes & ingredients
│   │   └── mealPlans.js      # CRUD routes for /api/v1/meal-plans
│   ├── utils/
│   │   ├── errors.js         # ApiError class & consistent error envelope helper
│   │   └── validators.js     # Request body, query, and ID validation helpers
│   ├── app.js                # Express app assembly, Swagger UI, error middleware
│   └── server.js             # Entry point (DB init, seed-if-empty, HTTP server)
├── tests/
│   ├── validators.test.js    # Unit tests for validators, errors, and seeder
│   ├── recipes.test.js       # Integration tests for recipes & ingredients
│   └── mealPlans.test.js     # Integration tests for meal plans & OpenAPI spec
├── .dockerignore
├── .env.example              # Environment variable template
├── .gitignore
├── Dockerfile                # Production Node.js 24 Alpine container image
├── package.json
└── README.md                 # User Guide & CI/CD Documentation (this file)
```

---

## Setup Instructions

### Prerequisites
- **Node.js `>= 22.5.0`** (tested on **Node.js v24.15.0** — uses the built-in `node:sqlite` and `node:test` modules, so no native compilation or external database server is required).

### 1. Clone and install dependencies
```bash
git clone <your-repo-url>
cd recipe-book-api
npm install
```

### 2. Configure environment (optional)
By default, the server listens on port `3000` and stores the SQLite file at `./data/recipes.db`. You can override either value using environment variables (see [.env.example](.env.example)):

```bash
# PowerShell
$env:PORT="3000"
$env:DB_PATH="./data/recipes.db"
```

```bash
# macOS / Linux
export PORT=3000
export DB_PATH=./data/recipes.db
```

### 3. Run the API server
```bash
npm start
```

On first launch, the database schema is created automatically and seeded with 3 sample recipes (including ingredients) and 3 meal plans so you can explore right away.

For auto-restart during development:
```bash
npm run dev
```

To run the seeder script standalone (idempotent — skips if recipes already exist):
```bash
npm run seed
```

### 4. Open interactive API documentation (Swagger UI)
- **Swagger UI:** `http://localhost:3000/api-docs`
- **Raw OpenAPI JSON:** `http://localhost:3000/openapi.json`
- **Raw OpenAPI YAML:** `http://localhost:3000/openapi.yaml`
- **Health Check:** `http://localhost:3000/health`

### 5. Run the automated test suite
```bash
npm test
```

Tests run against an isolated in-memory SQLite database (`:memory:`), so running them never modifies your local `data/recipes.db`.

---

## Quick Start Examples

### List all recipes
```bash
curl http://localhost:3000/api/v1/recipes
```

### Filter recipes by category and keyword
```bash
curl "http://localhost:3000/api/v1/recipes?category=dinner&search=pasta"
```

### Create a new recipe
```bash
curl -X POST http://localhost:3000/api/v1/recipes \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Avocado Toast",
    "description": "Crispy sourdough topped with mashed avocado and lime.",
    "instructions": "Toast bread, mash avocado with lime and salt, spread on toast.",
    "prep_time_minutes": 5,
    "cook_time_minutes": 3,
    "servings": 1,
    "category": "breakfast",
    "ingredients": [
      { "name": "Sourdough slice", "quantity": 2, "unit": "slices" },
      { "name": "Ripe avocado", "quantity": 1, "unit": "whole" }
    ]
  }'
```

### Update a recipe
```bash
curl -X PUT http://localhost:3000/api/v1/recipes/1 \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Roasted Garlic Butter Pasta",
    "description": "Updated recipe with slow-roasted garlic.",
    "instructions": "Boil pasta, roast garlic, toss with butter and parmesan.",
    "prep_time_minutes": 15,
    "cook_time_minutes": 25,
    "servings": 3,
    "category": "dinner"
  }'
```

### Schedule a meal plan
```bash
curl -X POST http://localhost:3000/api/v1/meal-plans \
  -H "Content-Type: application/json" \
  -d '{
    "plan_date": "2026-12-31",
    "meal_type": "dinner",
    "recipe_id": 1,
    "notes": "Serve with garlic bread."
  }'
```

### Delete a recipe
```bash
curl -X DELETE http://localhost:3000/api/v1/recipes/1
```

---

## API Design Choices

- **URL Versioning (`/api/v1`):** Prefixing all resource routes with `/api/v1` lets future breaking changes ship under `/api/v2` without breaking existing clients.
- **Plural Noun Resource Names:** Routes represent collections and items (`/recipes`, `/recipes/:id/ingredients`, `/meal-plans`) with zero action verbs in URLs (never `/deleteRecipe` or `?action=delete`).
- **Standard HTTP Methods:**
  - `GET` reads collections or individual resources (safe and idempotent)
  - `POST` creates new resources
  - `PUT` updates existing resources
  - `DELETE` removes resources
- **Meaningful HTTP Status Codes:**
  - `200 OK` — successful `GET`, `PUT`, and `DELETE` requests
  - `201 Created` — successful `POST` requests (with a `Location` header pointing to the new resource)
  - `400 Bad Request` — invalid IDs, malformed JSON, invalid query parameters, or failed body validation
  - `404 Not Found` — unknown route, missing recipe, missing ingredient, or missing meal plan
  - `500 Internal Server Error` — unexpected server errors (without leaking internal stack traces)
- **Consistent Error Envelope:** Every error response follows `{ "error": { "code", "message", "details?" } }`, making client-side error handling predictable and easy to document.
- **Relational Integrity in SQLite:** Foreign key enforcement (`PRAGMA foreign_keys = ON`) with `ON DELETE CASCADE` ensures deleting a recipe never leaves orphaned ingredients or broken meal plans.
- **Atomic Writes:** Creating or updating a recipe alongside its ingredients runs inside a SQLite transaction (`BEGIN` / `COMMIT` / `ROLLBACK`) so partial writes cannot occur.
- **Practical `PUT` Handling for Ingredients:** Supplying `ingredients` in `PUT /api/v1/recipes/:id` atomically replaces the recipe's ingredient list; omitting `ingredients` preserves the existing list.
- **Zero-Config Testing & Storage:** Using Node's built-in `node:sqlite` and `node:test` modules keeps setup fast and eliminates external database dependencies or native build tools on Windows, macOS, and Linux.

---

## CI/CD Pipeline

This repository includes an automated Continuous Integration and Continuous Deployment (CI/CD) pipeline defined in [.github/workflows/ci-cd.yml](.github/workflows/ci-cd.yml).

### Chosen Tools
| Role | Tool | Reason |
| --- | --- | --- |
| **CI/CD Platform** | **GitHub Actions** | Native to GitHub repositories, supports branch/PR triggers, manual dispatch, artifact uploads, and protected deployment environments. |
| **Containerization & Registry** | **Docker + GitHub Container Registry (`ghcr.io`)** | Packages the API into a reproducible `node:24-alpine` container image and stores versioned images (`latest`, `sha-<short>`) alongside a zipped distribution artifact. |
| **Deployment Target** | **Render** | Simple managed container hosting triggered via a secure Render Deploy Hook URL, with built-in HTTPS and health check verification. |

### Step-by-Step Pipeline Walkthrough

```mermaid
flowchart LR
    Push["Push to main / feature/*\n(or PR / Manual Trigger)"]
    Build["Build & Validate\n(npm ci + npm run build)"]
    Test["Run Unit & Integration Tests\n(npm test)"]
    Zip["Package Zipped Artifact\n(recipe-book-api-dist.zip)"]
    Docker["Build Docker Image\n(Push to GHCR on main)"]
    Gate{"Branch == main\n& CI Passed?"}
    Deploy["Trigger Render\nDeploy Hook"]
    Health["Verify Live\nGET /health (200 OK)"]

    Push --> Build --> Test
    Test -->|"Pass"| Zip --> Docker --> Gate
    Test -->|"Fail"| Stop["Pipeline Stops Immediately"]
    Gate -->|"Yes"| Deploy --> Health
    Gate -->|"No (feature/* or PR)"| Skip["Deploy Skipped"]
```

1. **Trigger:** Runs automatically on every `push` to `main` or `feature/**`, on every `pull_request` targeting `main`, and on demand via `workflow_dispatch`.
2. **Build (`ci` job):** Installs exact dependencies (`npm ci`) and runs `npm run build` (`scripts/build-check.js`), which syntax-checks every source file under `src/` and validates `docs/openapi.yaml`.
3. **Test (`ci` job):** Runs `npm test` (Node's built-in test runner) covering:
   - **Unit tests** (`tests/validators.test.js`) — validators, error helpers, and idempotent database seeder.
   - **Integration tests** (`tests/recipes.test.js`, `tests/mealPlans.test.js`) — full HTTP CRUD flows, cascade deletes, OpenAPI endpoints, and `/health` check against an isolated in-memory SQLite database.
   - If any test fails, the pipeline **stops immediately** and skips both artifact publishing and deployment.
4. **Artifact (`ci` & `build-docker` jobs):**
   - Packages `recipe-book-api-dist.zip` and uploads it as a GitHub Actions workflow artifact (`recipe-book-api-dist`, retained for 14 days).
   - Builds the production Docker image using [Dockerfile](Dockerfile). On `main` pushes (non-PR), logs in to **GHCR** and pushes the tagged image (`latest` and `sha-<short>`).
5. **Deployment Gate (`deploy` job):** Runs **only** when `ci` and `build-docker` succeed **and** the branch is `main` (and on manual runs when `deploy` input is `true`), guarded by the `production` GitHub Environment.
6. **Deploy (`deploy` job):** Sends an authenticated `POST` request to the `RENDER_DEPLOY_HOOK_URL` secret to trigger a live Render deployment.
7. **Post-Deploy Verification (`deploy` job):** Polls `RENDER_HEALTHCHECK_URL` (e.g., `https://<your-service>.onrender.com/health`) up to 18 times (10s interval after an initial 20s wait) and verifies HTTP `200` with `"status":"ok"` (confirming both API and SQLite connectivity). If unreachable, the job fails.

### Required GitHub Secrets (One-Time Setup)
In your GitHub repository, navigate to **Settings → Secrets and variables → Actions** and add:
- `RENDER_DEPLOY_HOOK_URL` — Deploy Hook URL from your Render Web Service (**Settings → Deploy Hook**).
- `RENDER_HEALTHCHECK_URL` — Full public health check URL (e.g., `https://recipe-book-api.onrender.com/health`).

> **Note:** On Render, configure your Web Service to deploy from the GHCR image (`ghcr.io/<your-github-username>/<repo-name>:latest`) or directly from the repository's `Dockerfile`, and set environment variable `PORT=3000` (or rely on Render's injected `PORT`) and `DB_PATH=/app/data/recipes.db`.

### How to Manually Trigger the Pipeline
**Option A — GitHub Web UI:**
1. Open your repository on GitHub and click the **Actions** tab.
2. Select **CI/CD Pipeline** from the left sidebar.
3. Click **Run workflow**.
4. Choose the branch (e.g., `main`), toggle **Run deployment to Render after CI passes** if desired, and click **Run workflow**.

**Option B — GitHub CLI (`gh`):**
```bash
# Run CI + Docker build + Render deploy on main
gh workflow run ci-cd.yml --ref main -f deploy=true

# Run CI + Docker build only (skip deploy)
gh workflow run ci-cd.yml --ref main -f deploy=false
```

### Live Demonstration Walkthrough (Deliverable 5)
To demonstrate the pipeline running end-to-end:
1. Push this folder to a GitHub repository with a `main` branch and configure the two Render secrets above.
2. Make a small change (for example, update the root `version` or add a field in `src/app.js` or a comment/text tweak).
3. Commit and push to `main`:
   ```bash
   git add .
   git commit -m "demo: small update to trigger CI/CD pipeline"
   git push origin main
   ```
4. Open the **Actions** tab on GitHub and watch **Build & Test → Build & Publish Docker Image → Deploy to Render & Verify Health** turn green.
5. Visit `https://<your-service>.onrender.com/health` (and `/`) in your browser or run `curl` to confirm the live deployment reflects the change.

### Local Build & Docker Verification
```bash
# Run build/syntax + OpenAPI check
npm run build

# Run full unit & integration test suite
npm test

# Build and run the production Docker container locally
docker build -t recipe-book-api:local .
docker run --rm -p 3000:3000 recipe-book-api:local
```
