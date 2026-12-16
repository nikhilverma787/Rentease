# RentEase — Multi-Property Household & Occupancy Management Platform

## Idea & Problem Solved

Traditional rental software is built around rigid lease paperwork and individual tenant logins—forcing families to create multiple accounts, hardcoding document types, and overwriting history whenever someone moves units or moves out.

**RentEase solves this by modeling the real world around Households and Occupancies:**
- **One Household, One Login:** A Primary Resident manages their household, family members, documents, policies, and bills without requiring separate logins for every family member.
- **Zero Code Changes for Landlords:** Property Admins dynamically define document requirements, versioned property policies, itemized bills (in integer paise), and UPI/QR manual payment instructions.
- **Complete History & Strict Isolation:** Move-outs, unit transfers, document resubmissions, and financial audits are preserved forever, backed by **PostgreSQL Row-Level Security (`NOBYPASSRLS`)** and Pundit authorization.

---

## Walkthrough

![RentEase Live Walkthrough](docs/media/rentease-walkthrough.gif)

- **Full HD Walkthrough Video:** [docs/media/rentease-walkthrough.mp4](docs/media/rentease-walkthrough.mp4) (covers Super Admin, Property Admin, Primary Resident, Dynamic Documents, Policies, Billing/Payments, and the isolated AI Helper)

---

## Architecture Highlights

- **Hierarchy**: Super Admin -> Property Admin -> Property -> Building / Block (optional) -> Unit -> Occupancy -> Primary Resident + Family Members, Documents, Policies, Bills, Manual Payments.
- **Multi-Tenant Defense in Depth**:
  - Server-side tenant resolution from verified membership/ownership (never trusts frontend property/occupancy/role IDs).
  - Pundit authorization policies on every endpoint.
  - `acts_as_tenant` scoping + PostgreSQL `ENABLE/FORCE ROW LEVEL SECURITY` on all 17 property-owned tables.
  - Non-owner application database role (`rentease_app`, `NOBYPASSRLS`) with transaction-local `set_config(..., true)`.
  - Append-only `audit_logs` (`UPDATE` and `DELETE` revoked from `rentease_app`).
- **Financial & Historical Integrity**:
  - All monetary values stored in integer minor units (INR paise).
  - Server-side bill totals, immutable issued snapshots, explicit adjustments/voids.
  - Manual payment verification queue; only verified `payment_allocations` affect bill balances.
  - Occupancy history, move-outs, unit transfers, document submission versions, and policy versions are preserved without overwriting.
- **Optional Isolated AI Assistant**:
  - `AI_ENABLED=false` by default; core RentEase works 100% when disabled.
  - Uses `ruby_llm` (pinned `2.2.3`) with Groq or Gemini via env allowlists and strictly restricted tools (calculator, curated public FAQ lookup) with zero database/R2/resident record access.

---

## One-Command Local Setup (Docker)

Run the entire stack (PostgreSQL with non-owner RLS role, Rails 8 API + auto-migrate/seed, Solid Queue worker, and React Vite frontend) with a single command:

```bash
docker compose up --build
```

Then open **http://localhost:5173** (API at **http://localhost:3000**, PostgreSQL exposed on host port `5435` to avoid colliding with any local Postgres on `5432`).

To stop everything:
```bash
docker compose down
```

---

## Deployment Plan

- **Free-Tier Deployment Plan ($0 Prototype / Demo + Production Upgrade Checklist):** [docs/FREE_DEPLOYMENT.md](docs/FREE_DEPLOYMENT.md) — Vercel (Frontend + same-origin `/api` proxy) + Render Free Docker (Rails 8 API + in-process Solid Queue) + Neon Free PostgreSQL (with `rentease_app` RLS role) + Cloudflare R2 Free (10 GB private storage).

---

## Manual Local Setup (Without Docker)

1. **PostgreSQL non-owner role**:
   ```sql
   CREATE ROLE rentease_app WITH LOGIN PASSWORD 'rentease_app_dev_password' NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;
   ```
2. **Backend (`backend/`)**:
   ```bash
   cd backend
   bundle install
   bundle exec rails db:create db:migrate db:seed
   bundle exec rails server -p 3000
   # In a separate terminal for Solid Queue jobs:
   bundle exec rails solid_queue:start
   ```
3. **Frontend (`frontend/`)**:
   ```bash
   cd frontend
   npm install
   npm run dev
   ```

## Seeded Demo Accounts (Password: `RentEase@123`)

- **Super Admin**: `superadmin@rentease.local`
- **Property Admin**: `admin@rentease.local`
- **Primary Resident**: `resident@rentease.local`

## Running Tests & Linters

- Backend RSpec (runs as non-owner `rentease_app` with RLS enforced):
  ```bash
  cd backend && bundle exec rspec
  ```
- Backend RuboCop:
  ```bash
  cd backend && bundle exec rubocop
  ```
- Frontend Vitest & Build:
  ```bash
  cd frontend && npm run lint && npm run test && npm run build
  ```
