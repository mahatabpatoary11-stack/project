# 🍽️🏨 DineResort OS — Restaurant & Resort Operating System

**By Mahatab · Ali Ishraq Patoary (Department of Computer)**

Live website with landing page, admin panel and Cloudflare D1 database.

## 🌐 Live Website
**Live URL: https://dineresort-os.mahatabpatoary11.workers.dev**

Deployed on Cloudflare Workers. Anyone can open the live URL,
view the landing page, and log in to the admin panel with the demo account.

**Demo login:** `admin` / `admin123` · `receptionist` / `recep123` · `waiter` / `waiter123`

## ✨ Features
- Landing page — dark + blue premium design, smooth animation in every category
- Admin panel — Dashboard KPI + charts, POS (Cash/bKash/Nagad/Card),
  Kitchen Display (New → Cooking → Ready), Orders, Tables, Menu,
  Inventory (low-stock alerts), Finance (revenue/expenses/profit),
  Rooms, Bookings, Customers, Staff, Billing with printable invoices
- Database page — live record counts, JSON backup, demo reset
- Search, Add/Edit/Delete, CSV export in every module

## 🛠️ Technology
- **Frontend:** HTML, CSS, JavaScript (`public/index.html`)
- **Backend:** Cloudflare Worker API (`src/worker.js`)
  - `POST /api/login` — role-based login, signed token
  - `GET /api/state` — read database state
  - `PUT /api/state` — save database state
- **Database:** Cloudflare D1 (`schema.sql`)

## 🚀 Deploy (Cloudflare)
```bash
npm install
npx wrangler d1 create dineresort-os-db   # put the database_id in wrangler.toml
npx wrangler deploy
```

## 💻 Run in VS Code
Open `public/index.html` with Live Server — it also works offline
with browser storage when no server is available.

## 🏭 Industrial Upgrade (v2)
- `database.sql` — complete MySQL schema: users, roles, restaurants, menu,
  tables, orders, resorts, rooms, bookings, payment_methods, payments,
  customers, staff, inventory, expenses, bills, audit_logs
- Public website shows all restaurants with food items and resorts;
  users select check-in/check-out days and book
- Payment gateway: bKash, Nagad, Rocket, Upay, Bank Transfer, Card —
  user pays, enters Transaction ID, booking stays **Pending Verification**
- Staff/Admin panel: monitor bookings, approve/reject payments
  (approval confirms the booking), manage restaurants, resorts and items
