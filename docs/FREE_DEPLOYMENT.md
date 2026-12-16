# RentEase — $0 / Free-Tier Deployment Plan

> [!WARNING]
> **Experimentation & Prototype Scope Only**  
> A free-tier deployment is ideal for demos, QA, and prototypes, **not** for live production resident PII or financial records (free tiers have sleep/cold-start limits, smaller connection pools, and limited automated backup retention).

---

## 1. $0 Free Stack Architecture

| Component | Free Provider | Free Tier Allowance | Why It Fits RentEase |
|---|---|---|---|
| **Frontend (React + Vite)** | **Vercel** or **Cloudflare Pages** | Unlimited static bandwidth | Builds `frontend/` and proxies `/api/*` so HTTP-only cookies stay same-origin (`SameSite=Lax`) |
| **Backend (Rails 8 API + Solid Queue)** | **Render** (Free Web Service, Docker) or **Koyeb** (Free Eco Web Service) | 750 hrs/mo (sleeps after 15 min idle on Render) | Runs [backend/Dockerfile](file:///home/rails/Nikhil/Grow/main/Rentease/backend/Dockerfile) with `SOLID_QUEUE_IN_PUMA=true` (no extra worker container cost!) |
| **Database (PostgreSQL 16 + RLS)** | **Neon** (Free Tier) | 0.5 GB storage, branching, custom SQL roles | Supports creating the non-owner `rentease_app` (`NOBYPASSRLS`) role required for PostgreSQL Row-Level Security |
| **Private File Storage** | **Cloudflare R2** (Free Tier) | 10 GB/month storage, zero egress fees | S3-compatible private bucket wired into Active Storage (`STORAGE_SERVICE=cloudflare_r2`) |
| **Transactional Email** | **Resend** or **Brevo** (Free Tier) | 100–300 emails/day | Standard SMTP credentials via Rails Action Mailer |
| **Optional AI Assistant** | **Groq** or **Google AI Studio (Gemini)** | Free API rate-limited tier (or keep `AI_ENABLED=false`) | Server-side `AI_PROVIDER` env switch; zero cost when disabled |

---

## 2. Step-by-Step Deployment Guide

### Step 1: Provision PostgreSQL on Neon (Free) & Create RLS Role
1. Create a free project in **Neon** (PostgreSQL 16) and copy the owner connection string (e.g. `postgres://neondb_owner:...@ep-xxx.neon.tech/neondb?sslmode=require`).
2. In the Neon SQL Editor, create the non-owner application role (`NOBYPASSRLS`) so PostgreSQL Row-Level Security is strictly enforced at runtime:
   ```sql
   CREATE ROLE rentease_app
     WITH LOGIN PASSWORD 'CHOOSE_A_STRONG_PASSWORD'
     NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;
   ```
3. Keep **two** URLs ready:
   - **Owner URL** (`OWNER_DATABASE_URL`, for running migrations): `postgres://neondb_owner:...@ep-xxx.neon.tech/neondb?sslmode=require`
   - **App Runtime URL** (`DATABASE_URL`, for running the API): `postgres://rentease_app:CHOOSE_A_STRONG_PASSWORD@ep-xxx.neon.tech/neondb?sslmode=require`

### Step 2: Create Private Cloudflare R2 Bucket (Free 10 GB)
1. In Cloudflare Dashboard → **R2 Object Storage**, create a bucket named `rentease-private` (keep **Public Access disabled**).
2. Create an R2 API Token with **Object Read & Write** scoped to `rentease-private`.
3. Note:
   - `R2_ACCESS_KEY_ID`
   - `R2_SECRET_ACCESS_KEY`
   - `R2_ENDPOINT` (`https://<ACCOUNT_ID>.r2.cloudflarestorage.com`)
   - `R2_BUCKET=rentease-private`

### Step 3: Run Initial Migrations & Seed Data
From your local machine (using the Neon **Owner** URL once to create tables, RLS policies, and grant permissions to `rentease_app`):
```bash
cd backend
DATABASE_URL="postgres://neondb_owner:...@ep-xxx.neon.tech/neondb?sslmode=require" \
  RAILS_ENV=production \
  RENTEASE_APP_DB_USER=rentease_app \
  RENTEASE_OWNER_DB_USER=neondb_owner \
  bundle exec rails db:migrate rentease:grant_app_permissions db:seed
```
*(After seeding, change the default demo account passwords immediately.)*

### Step 4: Deploy Rails 8 API on Render (Free Docker Web Service)
1. Push your repository to GitHub.
2. In **Render** → **New +** → **Web Service** → connect your GitHub repo:
   - **Root Directory**: `backend`
   - **Runtime**: `Docker` (uses `backend/Dockerfile`)
   - **Instance Type**: `Free`
   - **Health Check Path**: `/up`
3. Set these **Environment Variables** in Render:
   ```dotenv
   RAILS_ENV=production
   SECRET_KEY_BASE=<generate with: ruby -rsecurerandom -e "puts SecureRandom.hex(64)">
   RAILS_MASTER_KEY=<contents of backend/config/master.key>
   DATABASE_URL=<App Runtime URL using rentease_app>
   SOLID_QUEUE_IN_PUMA=true
   RAILS_MAX_THREADS=3
   WEB_CONCURRENCY=1
   STORAGE_SERVICE=cloudflare_r2
   R2_ACCESS_KEY_ID=<your-r2-access-key>
   R2_SECRET_ACCESS_KEY=<your-r2-secret-key>
   R2_ENDPOINT=<https://ACCOUNT_ID.r2.cloudflarestorage.com>
   R2_BUCKET=rentease-private
   R2_REGION=auto
   FRONTEND_ORIGIN=https://your-rentease-app.vercel.app
   APP_BASE_URL=https://your-rentease-app.vercel.app
   SESSION_COOKIE_SECURE=true
   AI_ENABLED=false
   ```
4. Deploy and verify `https://your-rentease-api.onrender.com/api/v1/health` returns `{"data":{"status":"ok"}}`.

### Step 5: Deploy React Frontend on Vercel (Free) with Same-Origin `/api` Proxy
Keeping `/api/*` proxied through Vercel avoids cross-domain cookie restrictions (`SameSite=Lax` works out of the box):
1. Add `frontend/vercel.json` (replace the Render URL with yours):
   ```json
   {
     "rewrites": [
       { "source": "/api/:path*", "destination": "https://your-rentease-api.onrender.com/api/:path*" },
       { "source": "/(.*)", "destination": "/index.html" }
     ]
   }
   ```
2. In **Vercel** → **Add New Project** → select your repo:
   - **Root Directory**: `frontend`
   - **Framework Preset**: `Vite`
   - **Build Command**: `npm run build`
   - **Output Directory**: `dist`
3. Deploy! Visit `https://your-rentease-app.vercel.app` and sign in.

---

## 3. Keeping the Free Tier Healthy
- **Cold Starts**: Render Free sleeps after 15 minutes of inactivity (~30–50s first wake-up). Ping `/up` only if needed for demos, respecting provider limits.
- **In-Process Jobs**: `SOLID_QUEUE_IN_PUMA=true` runs background notification jobs inside the web container at $0 cost; when upgrading to production, split Solid Queue into a dedicated worker service.
- **Upgrading to Production**: Move to an always-on Rails server, enable Neon/managed Postgres Point-in-Time Recovery (PITR) backups, configure SMTP + error monitoring (Sentry), and keep R2 private.
