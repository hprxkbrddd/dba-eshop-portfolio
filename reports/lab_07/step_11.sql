CREATE INDEX idx_orders_active ON orders(status)
    WHERE status IN ('pending', 'processing');
