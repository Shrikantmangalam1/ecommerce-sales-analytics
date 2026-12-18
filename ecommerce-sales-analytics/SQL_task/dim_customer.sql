-- NULLs or blanks would break the joins later (expect 0)
SELECT COUNT(*) FROM stg_orders
WHERE customer_name IS NULL OR TRIM(customer_name) = ''
   OR segment IS NULL OR TRIM(segment) = '';

-- Hidden spaces or case differences can create duplicate customers (expect 0)
SELECT COUNT(*) FROM stg_orders
WHERE customer_name <> TRIM(customer_name) OR segment <> TRIM(segment);

-- How many distinct customer + segment pairs? (expect 798)
SELECT COUNT(*) FROM (SELECT DISTINCT customer_name, segment FROM stg_orders) t;


CREATE TABLE dim_customer (
    customer_key  INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    segment       VARCHAR(30)  NOT NULL,
    UNIQUE (customer_name, segment)
);

INSERT INTO dim_customer (customer_name, segment)
SELECT DISTINCT customer_name, segment
FROM stg_orders
ORDER BY customer_name, segment;

select * from dim_customer;

SELECT * FROM dim_customer WHERE customer_name = 'Unknown';
SELECT COUNT(*)                                    -- expect 0
FROM stg_orders s
LEFT JOIN dim_customer c
       ON c.customer_name = s.customer_name AND c.segment = s.segment
WHERE c.customer_key IS NULL;