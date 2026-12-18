CREATE TABLE fact_orders (
    order_key      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id       VARCHAR(30) NOT NULL,
    order_date     DATE,
    ship_date      DATE,
    ship_mode      VARCHAR(30),
    order_priority VARCHAR(20),
    customer_key   INT REFERENCES dim_customer(customer_key),
    geo_key        INT REFERENCES dim_geography(geo_key),
    product_key    INT REFERENCES dim_product(product_key),
    sales          NUMERIC(12,2),
    quantity       INT,
    discount       NUMERIC(5,3),
    profit         NUMERIC(12,2),
    shipping_cost  NUMERIC(12,2)
);

INSERT INTO fact_orders (order_id, order_date, ship_date, ship_mode, order_priority,
                         customer_key, geo_key, product_key,
                         sales, quantity, discount, profit, shipping_cost)
SELECT s.order_id,
       to_timestamp(s.order_date, 'MM/DD/YYYY HH24:MI')::date,
       to_timestamp(s.ship_date,  'MM/DD/YYYY HH24:MI')::date,
       s.ship_mode, s.order_priority,
       c.customer_key, g.geo_key, p.product_key,
       s.sales, s.quantity, s.discount, s.profit, s.shipping_cost
FROM stg_orders s
JOIN dim_customer  c ON c.customer_name = s.customer_name AND c.segment = s.segment
JOIN dim_geography g ON g.state = s.state AND g.country = s.country
JOIN dim_product   p ON p.product_id = s.product_id AND p.product_name = s.product_name;


SELECT COUNT(*), SUM(sales), SUM(profit), SUM(quantity) FROM stg_orders;
SELECT COUNT(*), SUM(sales), SUM(profit), SUM(quantity) FROM fact_orders;



SELECT MIN(order_date), MAX(order_date),
       COUNT(*) FILTER (WHERE ship_date < order_date) AS ship_before_order,
       COUNT(*) FILTER (WHERE order_date IS NULL OR ship_date IS NULL) AS null_dates
FROM fact_orders;

SELECT
    g.market,
    ROUND(SUM(f.sales), 2)                                     AS revenue,
    ROUND(100.0 * SUM(f.sales) / SUM(SUM(f.sales)) OVER (), 2) AS revenue_share_pct,
    ROUND(SUM(f.profit), 2)                                    AS profit,
    ROUND(100.0 * SUM(f.profit) / SUM(f.sales), 2)             AS profit_margin_pct,
    COUNT(DISTINCT f.order_id)                                 AS orders,
    ROUND(SUM(f.sales) / COUNT(DISTINCT f.order_id), 2)        AS avg_order_value
FROM fact_orders f
JOIN dim_geography g ON f.geo_key = g.geo_key
GROUP BY g.market
ORDER BY revenue DESC;
SELECT
    g.market,
    ROUND(SUM(f.sales), 2)                                     AS revenue,
    ROUND(100.0 * SUM(f.sales) / SUM(SUM(f.sales)) OVER (), 2) AS revenue_share_pct,
    ROUND(SUM(f.profit), 2)                                    AS profit,
    ROUND(100.0 * SUM(f.profit) / SUM(f.sales), 2)             AS profit_margin_pct,
    COUNT(DISTINCT f.order_id)                                 AS orders,
    ROUND(SUM(f.sales) / COUNT(DISTINCT f.order_id), 2)        AS avg_order_value
FROM fact_orders f
JOIN dim_geography g ON f.geo_key = g.geo_key
GROUP BY g.market
ORDER BY revenue DESC;

SELECT ROUND(SUM(revenue), 2) AS total_revenue
FROM (
    SELECT SUM(f.sales) AS revenue
    FROM fact_orders f
    JOIN dim_geography g ON f.geo_key      = g.geo_key
    JOIN dim_product   p ON f.product_key  = p.product_key
    JOIN dim_customer  c ON f.customer_key = c.customer_key
    GROUP BY g.market, p.category, c.segment
) t;
-- expect 12634951.00