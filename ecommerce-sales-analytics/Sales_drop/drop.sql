with Yearly_sales_profit as (select 
extract(month from order_date) as order_month,
extract(year from order_date) as order_year,
sales, profit, shipping_cost
from fact_orders)

select  order_month, round(avg(sales),2) as avg_sales, round(avg(profit),2) as avg_profit, 
round(avg(shipping_cost),2) as avg_shipping_cost
from Yearly_sales_profit
group by order_month
order by order_month asc;

with base as (
  select extract(year from order_date)  as order_year,
         extract(month from order_date) as order_month,
         order_id, customer_key, order_date, sales, profit
  from fact_orders)
select order_year, order_month,
       count(*) as order_lines,
       count(distinct (order_id, customer_key, order_date)) as orders,
       count(distinct customer_key) as active_customers,
       round(sum(sales)) as sales,
	   round(sum(sales)/count(distinct (order_id, customer_key, order_date)),2) as sales_per_orders
from base
group by 1, 2
order by 1, 2;



select extract(year from order_date)::int as yr,
       case
           when extract(month from order_date) in (1, 4, 7, 10) then 1
           when extract(month from order_date) in (2, 5, 8, 11) then 2
           else 3
       end as month_in_quarter,
       round(avg(discount)::numeric, 3) as avg_discount,
       round(100.0 * avg((discount > 0)::int), 1) as pct_lines_discounted,
       round(sum(discount)::numeric, 1) as sum_discount,
       count(*) as order_lines
from fact_orders
group by 1, 2
order by 1, 2;

--Day 2
--each category's total sales in the 3rd month of each quarter.
select p.category,
round(100.0 * sum(f.sales) filter (where extract(month from f.order_date)::int % 3 = 0)
             / sum(f.sales), 1) as pct_sales_in_month3,
       round(sum(f.sales)) as total_sales
from fact_orders f
left join dim_product p on f.product_key = p.product_key
group by p.category
order by p.category;

-- for furniture sales percent 41.3, office- 39.5, technology- 39.2 percent
--by region
select g.region,
       round(100.0 * sum(f.sales) filter (where extract(month from f.order_date)::int % 3 = 0)
             / sum(f.sales), 1)   as pct_sales_in_month3,
       round(sum(f.sales))        as total_sales
from fact_orders f
join dim_geography g on g.geo_key = f.geo_key
group by 1
order by 1;
--regional check

select c.segment,
       round(100.0 * count(*) filter (where extract(month from f.order_date)::int % 3 = 0)
             / count(*), 1) as pct_lines_in_month3,
       count(*) as order_lines
from fact_orders f
join dim_customer c on c.customer_key = f.customer_key
group by 1 order by 1;

--for each month are what time of month orders came,

select (extract(month from order_date)::int % 3 = 0)   as quarter_end_month,
       round(100.0 * count(*) filter (where extract(day from order_date)::int >= 21)
             / count(*), 1)                             as pct_lines_after_day_21,
       count(*)                                         as order_lines
from fact_orders
group by 1 order by 1;















