-- Source schema for the CDC demo: a small online shop.
CREATE SCHEMA shop;

CREATE TABLE shop.customers (
    customer_id  SERIAL PRIMARY KEY,
    name         VARCHAR(100) NOT NULL,
    email        VARCHAR(150) UNIQUE NOT NULL,
    country      VARCHAR(50),
    created_at   TIMESTAMP NOT NULL DEFAULT now(),
    updated_at   TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE shop.products (
    product_id   SERIAL PRIMARY KEY,
    name         VARCHAR(100) NOT NULL,
    category     VARCHAR(50),
    price        NUMERIC(10,2) NOT NULL,
    updated_at   TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE shop.orders (
    order_id     SERIAL PRIMARY KEY,
    customer_id  INT NOT NULL REFERENCES shop.customers(customer_id),
    product_id   INT NOT NULL REFERENCES shop.products(product_id),
    quantity     INT NOT NULL CHECK (quantity > 0),
    status       VARCHAR(20) NOT NULL DEFAULT 'PLACED',
    created_at   TIMESTAMP NOT NULL DEFAULT now(),
    updated_at   TIMESTAMP NOT NULL DEFAULT now()
);

-- Send full "before" values on updates and deletes, so CDC events are complete.
ALTER TABLE shop.customers REPLICA IDENTITY FULL;
ALTER TABLE shop.products  REPLICA IDENTITY FULL;
ALTER TABLE shop.orders    REPLICA IDENTITY FULL;

INSERT INTO shop.customers (name, email, country) VALUES
  ('Asha Tan',   'asha@example.com',  'Singapore'),
  ('Ravi Kumar', 'ravi@example.com',  'India'),
  ('Mei Lin',    'mei@example.com',   'Malaysia');

INSERT INTO shop.products (name, category, price) VALUES
  ('Laptop Stand', 'Accessories', 49.90),
  ('USB-C Hub',    'Accessories', 35.00),
  ('Monitor 27"',  'Displays',   329.00);

INSERT INTO shop.orders (customer_id, product_id, quantity, status) VALUES
  (1, 1, 1, 'PLACED'),
  (2, 3, 2, 'SHIPPED'),
  (3, 2, 1, 'DELIVERED');