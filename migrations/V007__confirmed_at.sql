ALTER TABLE orders ADD COLUMN confirmed_at TIMESTAMPTZ;
UPDATE orders SET confirmed_at=created_at WHERE confirmed_at IS NULL;
ALTER TABLE orders ADD CONSTRAINT orders_confirmed_at_nn CHECK (confirmed_at IS NOT NULL) NOT VALID;
ALTER TABLE orders VALIDATE CONSTRAINT orders_confirmed_at_nn;
ALTER TABLE orders ALTER COLUMN confirmed_at SET NOT NULL;
ALTER TABLE orders DROP CONSTRAINT orders_confirmed_at_nn;
