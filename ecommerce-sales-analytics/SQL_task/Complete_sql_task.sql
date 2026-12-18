--Q1. Top 10 profitable Products.
select dp.product_name, sum(f.profit) as total_profit
from dim_product dp
left join fact_orders f on dp.product_key=f.product_key
group by dp.product_name 
order by total_profit desc
limit 10;
-------------------------------------------------------------

--Q2. Top 10 Customers by sales

select dc.customer_name, sum(f.sales) as total_sales
from dim_customer dc
left join fact_orders f on dc.customer_key = f.customer_key 
group by dc.customer_name
order by total_sales desc
limit 10;
-----------------------------------------------------------------

	--Q3. Region-wise total sales

select dg.region, sum(f.sales) as region_total_sales
from dim_geography dg
left join fact_orders f on dg.geo_key = f.geo_key
group by dg.region
order by region_total_sales desc;
-----------------------------------------------------------------

--Q4. Category-wise average Profit

select dp.category, round(avg(f.profit),2) as category_average_profit
from dim_product dp
left join fact_orders f on dp.product_key = f.product_key
group by dp.category
order by category_average_profit;
------------------------------------------------------------------

--Q5.Highest discount category
select dp.category, round(100 * avg(f.discount), 2) as avg_discount_pct
from dim_product dp
left join fact_orders f on dp.product_key = f.product_key
group by dp.category
order by avg_discount_pct desc;
---------------------------------------------------------------------

--Q6. Orders with negative profits
select order_id,customer_key, product_key,sales,profit 
from fact_orders
where profit<0
order by profit asc;
-----------------------------------------------------------------------

--Q7 Monthly sales trends 

with Monthly as (
select 
      date_trunc('month',order_date)::date as month,
      sum(sales) as monthly_sales,
		  count(distinct (order_id,customer_key,order_date)) as order_count,
	  sum(profit) as monthly_profits
from fact_orders
group by date_trunc('month',order_date)
)

select 
      month,
	  monthly_sales,
	  order_count,
	  monthly_profits,
	  round(
	       (100*monthly_profits/nullif(monthly_sales,0))
	  ,2) as monthly_profit_percentage,
	  round(
	        (100*(monthly_profits-lag(monthly_profits) over(order by month)))
			/nullif(lag(monthly_profits) over(order by month),0)
	  ,2) as month_over_month_percentage
	  from monthly
	  order by month;
-----------------------------------------------------------------------------------

--Q8. Market-wise revenue analysis
--8.1 Market summary

select 
      dg.market,
	  sum(f.sales) as revenue_per_market,
	  round(100*sum(f.sales)/ sum(sum(f.sales)) over(),2) as revenue_per_market_percentage,
	  sum(f.profit) as profit_per_market,
	  round(100*sum(f.profit)/sum(f.sales),2) as profit_margin_percentage,
	  count(distinct (f.order_id,f.customer_key,f.order_date)) as total_orders_count,
	  round(sum(f.sales)/count(distinct (f.order_id,f.customer_key,f.order_date)),2) as average_order_value
from fact_orders f
left join dim_geography dg on f.geo_key = dg.geo_key
group by dg.market
order by revenue_per_market desc;

--8.2 Revenue and growth by market and year

with market_year as (
select
      dg.market,
      extract(year from f.order_date)::int as year,
      sum(f.sales) as revenue,
      sum(f.profit) as profit
from fact_orders f
left join dim_geography dg on f.geo_key = dg.geo_key
group by dg.market, extract(year from f.order_date)
)

select
    market,
    year,
    round(revenue, 2) as revenue,
    round(100.0 * profit / revenue, 2) as profit_margin_percentage,
    round(100.0 * (revenue - lag(revenue) over (partition by market order by year))
          / nullif(lag(revenue) over (partition by market order by year),0)
    ,2) as year_on_year_percentage
from market_year
order by market, year;

--8.3 Top 3 countries in each market
with market_country_rnk as (
    select dg.market, dg.country, sum(f.sales) as revenue,
    dense_rank() over (partition by dg.market order by sum(f.sales) desc) as rnk
    from fact_orders f
    left join dim_geography dg on f.geo_key = dg.geo_key
    group by dg.market, dg.country
)
select * from market_country_rnk
where rnk<=3;
----------------------------------------------------------------------------------------

--Q9. Top-performing sub_category

with sub_category as (
    select dp.category, dp.sub_category, sum(sales) as revenue,
	dense_rank() over (partition by dp.category order by sum(sales) desc) as rnk
	from dim_product dp
	left join fact_orders f on dp.product_key = f.product_key
	group by dp.category, dp.sub_category
)
select * from sub_category
where rnk=1;
--------------------------------------------------------------------------------------

--Q10. Ship-mode usage analysis.
--Summary: number of orders, order lines, revenue per ship_mode, profit per ship_mode, total_shipping_cost, average_ship_date.
select 
      ship_mode,count(distinct (order_id,customer_key,order_date)) as orders,count(*) as order_lines,
	  round(100* count(*)/sum(count(*)) over(),2) as line_share_percentage,
	  sum(sales) as revenue, sum(profit) as profits, sum(shipping_cost) as total_shipping_cost,
	  round(avg(ship_date - order_date),2) as avg_ship_date
from fact_orders
group by ship_mode
order by revenue desc;


--Insights.
--market generates highest revenue.

select dg.market, sum(sales) as revenue, (select sum(sales) from fact_orders) as total_revenue,
round(100*sum(sales)/(select sum(sales) from fact_orders),2) as revenue_percentage
from dim_geography dg 
left join fact_orders f on dg.geo_key=f.geo_key
group by dg.market
order by revenue desc;

select sum(profit) from stg_orders_backup;

--Which categories are least profitable?

select dp.category, sum(profit) as total_profits,
       (select sum(profit) from fact_orders) as total_combined_profit,
       round(100*sum(profit)/(select sum(profit) from fact_orders),2) as profit_percentage
from fact_orders f
left join dim_product dp on f.product_key=dp.product_key
group by dp.category
order by total_profits asc;


select ship_mode,
       count(*) as order_lines,
       round(100.0 * count(*) / sum(count(*)) over (), 2) as share_pct
from fact_orders
group by ship_mode
order by order_lines desc;