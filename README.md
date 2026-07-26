# Inventory and Order Management System

A MySQL-based database system for managing e-commerce inventory,
orders, and customer data — built as a data engineering lab project
for AmaliTech's Module DEM03.

## Overview

This system tracks products, customers, orders, and inventory changes,
with automated stock deduction, order total calculation, and customer
tier categorization handled entirely at the database level via
triggers and stored procedures.

## Project Structure

**`sql/`**
- `schema.sql` — Table definitions, constraints, relationships
- `seed_data.sql` — Sample products and customers
- `operations.sql` — Real order-placement transactions (history)
- `procedures.sql` — Stock replenishment procedure
- `triggers.sql` — Automation: stock deduction, totals, tiers
- `reports.sql` — Business reporting queries
- `views.sql` — Reusable views (order summary, low stock)

**`docs/`**
- `erd.pdf` — Entity-relationship diagram
- `architecture.md` — Design decisions and rationale
- `data_corrections_log.md` — Honest log of real issues found & fixed

## Setup

1. Run `sql/schema.sql` to create all tables and constraints.
2. Run `sql/seed_data.sql` to populate sample products and customers.
3. Run `sql/procedures.sql` and `sql/triggers.sql` to install automation.
4. Run `sql/views.sql` to create reporting views.
5. See `sql/operations.sql` for example order placements, and
   `sql/reports.sql` for example reporting queries.

## Key Design Decisions

See `docs/architecture.md` for full reasoning behind schema choices
(e.g., why `order_details.unit_price` duplicates `products.price`,
why `VARCHAR` was chosen over `ENUM` for certain columns, and a
verified finding on MySQL's automatic foreign-key indexing behavior).

## Development Notes

This project intentionally documents real mistakes made and corrected
during development — see `docs/data_corrections_log.md` — rather than
presenting a sanitized history. This reflects genuine use of the
system's own audit trail (`inventory_logs`) for its intended purpose.