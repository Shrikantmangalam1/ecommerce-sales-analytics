-- NULLs or blanks (expect 0)
SELECT COUNT(*) FROM stg_orders
WHERE product_id IS NULL OR TRIM(product_id) = ''
   OR product_name IS NULL OR category IS NULL OR sub_category IS NULL;

-- Hidden spaces (expect 0)
SELECT COUNT(*) FROM stg_orders
WHERE product_id <> TRIM(product_id) OR product_name <> TRIM(product_name);

-- Does each product_id have one name, category and sub_category? (expect 0 rows)
SELECT product_id,
       COUNT(DISTINCT product_name) AS names,
       COUNT(DISTINCT category)     AS categories,
       COUNT(DISTINCT sub_category) AS sub_categories
FROM stg_orders
GROUP BY product_id
HAVING COUNT(DISTINCT product_name) > 1
    OR COUNT(DISTINCT category) > 1
    OR COUNT(DISTINCT sub_category) > 1;

-- How many distinct products?
SELECT COUNT(DISTINCT product_id) FROM stg_orders;

--handling the hiddenspace problem

-- See what they look like
SELECT order_id, '[' || product_id || ']' AS pid, '[' || product_name || ']' AS pname
FROM stg_orders
WHERE product_id <> TRIM(product_id) OR product_name <> TRIM(product_name);

UPDATE stg_orders
SET product_name = TRIM(product_name)
WHERE product_name <> TRIM(product_name);
---done with trailing spaces.
--now handling the 2 name problem

SELECT COUNT(*) FROM (
    SELECT product_id
    FROM stg_orders
    GROUP BY product_id
    HAVING COUNT(DISTINCT product_name) > 1
) t;


SELECT product_id, product_name, COUNT(*) AS order_lines, ROUND(SUM(sales), 2) AS sales
FROM stg_orders
WHERE product_id IN (
    SELECT product_id FROM stg_orders
    GROUP BY product_id
    HAVING COUNT(DISTINCT product_name) > 1
)
GROUP BY product_id, product_name
ORDER BY product_id, order_lines DESC
LIMIT 30;
--1 product_id has 2 different products associated with them.

SELECT COUNT(*) FROM (
    SELECT product_id, product_name
    FROM stg_orders
    GROUP BY product_id, product_name
    HAVING COUNT(DISTINCT category) > 1 OR COUNT(DISTINCT sub_category) > 1
) t;

SELECT COUNT(*) FROM (SELECT DISTINCT product_id, product_name FROM stg_orders) t;
---product_id+product_name is uniques so its the composite key
CREATE TABLE dim_product (
    product_key  INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id   VARCHAR(30)  NOT NULL,
    product_name VARCHAR(255) NOT NULL,
    category     VARCHAR(50),
    sub_category VARCHAR(50),
    UNIQUE (product_id, product_name)
);

INSERT INTO dim_product (product_id, product_name, category, sub_category)
SELECT DISTINCT product_id, product_name, category, sub_category
FROM stg_orders
ORDER BY product_id, product_name;

SELECT COUNT(*) FROM dim_product;   -- expect 10766

SELECT COUNT(*)                     -- expect 0
FROM stg_orders s
LEFT JOIN dim_product p
       ON p.product_id = s.product_id AND p.product_name = s.product_name
WHERE p.product_key IS NULL;

SELECT 'dim_customer'  AS tbl, COUNT(*) FROM dim_customer    -- 798
UNION ALL
SELECT 'dim_geography', COUNT(*) FROM dim_geography          -- 1119
UNION ALL
SELECT 'dim_product',   COUNT(*) FROM dim_product;   



