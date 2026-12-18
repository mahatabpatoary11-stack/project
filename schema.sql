-- DineResort OS — Cloudflare D1 database schema
-- By Mahatab · Ali Ishraq Patoary (Department of Computer)
CREATE TABLE IF NOT EXISTS records (
  collection TEXT NOT NULL,   -- rooms, bookings, tables, menu, orders,
                              -- customers, staff, bills, inventory, expenses
  id TEXT NOT NULL,
  data TEXT NOT NULL,         -- JSON record
  PRIMARY KEY (collection, id)
);
CREATE INDEX IF NOT EXISTS idx_records_collection ON records(collection);
