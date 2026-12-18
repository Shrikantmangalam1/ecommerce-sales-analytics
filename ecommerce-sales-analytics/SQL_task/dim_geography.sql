-- NULLs or blanks (expect 0)
SELECT COUNT(*) FROM stg_orders
WHERE state IS NULL OR TRIM(state) = ''
   OR country IS NULL OR TRIM(country) = '';

-- Hidden spaces (expect 0)
SELECT COUNT(*) FROM stg_orders
WHERE state <> TRIM(state) OR country <> TRIM(country);

-- Does each state + country map to exactly one market and region? (expect 0 rows)
SELECT state, country, COUNT(DISTINCT market) AS markets, COUNT(DISTINCT region) AS regions
FROM stg_orders
GROUP BY state, country
HAVING COUNT(DISTINCT market) > 1 OR COUNT(DISTINCT region) > 1;

-- How many distinct locations will the table hold?
SELECT COUNT(*) FROM (SELECT DISTINCT state, country FROM stg_orders) t;

SELECT state, country, market, region, COUNT(*) AS order_lines, ROUND(SUM(sales), 2) AS sales
FROM stg_orders
WHERE country IN ('Austria', 'Mongolia')
GROUP BY state, country, market, region
ORDER BY country, state, market;

SELECT country, market, region,
       COUNT(*) AS order_lines,
       ROUND(SUM(sales), 2) AS sales
FROM stg_orders
WHERE country IN (
    SELECT country
    FROM stg_orders
    GROUP BY country
    HAVING COUNT(DISTINCT market) > 1 OR COUNT(DISTINCT region) > 1
)
GROUP BY country, market, region
ORDER BY country, order_lines DESC;

--us is fine; only need to fix the labeling issue with Australia and Mongolia.
-- 1. Backup (keeps the original labels)
CREATE TABLE stg_orders_backup AS SELECT * FROM stg_orders;

-- 2. Fixes
UPDATE stg_orders
SET market = 'EU', region = 'Central'
WHERE country = 'Austria';

UPDATE stg_orders
SET market = 'APAC', region = 'North Asia'
WHERE country = 'Mongolia';

--market and region for both the countries are now fixed .so recheck the country region count
-- Re-run the original check (expect 0 rows)
SELECT state, country
FROM stg_orders
GROUP BY state, country
HAVING COUNT(DISTINCT market) > 1 OR COUNT(DISTINCT region) > 1;

-- Total sales must be unchanged
SELECT SUM(sales) FROM stg_orders;
SELECT SUM(sales) FROM stg_orders_backup;
---- now the country is labeled to one market and region and sum of sales in backup and main table are equal . so lets create the dim_geography table
CREATE TABLE dim_geography (
    geo_key INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    state   VARCHAR(100) NOT NULL,
    country VARCHAR(100) NOT NULL,
    market  VARCHAR(30),
    region  VARCHAR(50),
    UNIQUE (state, country)
);
INSERT INTO dim_geography (state, country, market, region)
SELECT DISTINCT state, country, market, region
FROM stg_orders
ORDER BY country, state;
--table creation
SELECT COUNT(*) FROM dim_geography;

SELECT COUNT(*)                       
FROM stg_orders s
LEFT JOIN dim_geography g ON g.state = s.state AND g.country = s.country
WHERE g.geo_key IS NULL;
-- check if count that no country and state is left null 

select * from dim_geography;





