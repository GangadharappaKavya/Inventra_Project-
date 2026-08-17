-- ============================================================
-- MIGRATION: add stock_received column to purchase_orders
-- Run this ONLY if you already have an existing Inventra database
-- (the full inventra.sql already includes this column for fresh installs)
-- ============================================================

ALTER TABLE purchase_orders
  ADD COLUMN stock_received TINYINT(1) NOT NULL DEFAULT 0
  COMMENT '1 once items have actually been added to inventory (only when status=COMPLETED and payment_status=PAID)';

-- Backfill: any PO that is already COMPLETED AND already PAID is assumed to have
-- had its stock received under the old logic.
UPDATE purchase_orders
SET stock_received = 1
WHERE status = 'COMPLETED' AND payment_status = 'PAID';
