create table amazon_brazil.customers (
customer_id varchar primary key,
customer_unique_id varchar,
customer_zip_code_prefix int
);


CREATE TABLE amazon_brazil.orders (
    order_id VARCHAR PRIMARY KEY,
    customer_id VARCHAR,
    order_status VARCHAR,
    order_purchase_timestamp TIMESTAMP,
    order_approved_at TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP,
    FOREIGN KEY (customer_id) REFERENCES amazon_brazil.customers(customer_id)
);


CREATE TABLE amazon_brazil.payments (
    order_id VARCHAR,
    payment_sequential int,
    payment_type VARCHAR,
    payment_installments int,
	payment_value int,
    FOREIGN KEY (order_id) REFERENCES amazon_brazil.orders(order_id)
);


CREATE TABLE amazon_brazil.seller (
    seller_id VARCHAR PRIMARY KEY,
    seller_zip_code_prefix int
);


CREATE TABLE amazon_brazil.order_items (
    order_id VARCHAR,
	order_item_id int,
	product_id varchar,
    seller_id VARCHAR,
    shipping_limit_date TIMESTAMP,
    price int,
	freight_value int,
    FOREIGN KEY (order_id) REFERENCES amazon_brazil.orders(order_id),
	FOREIGN KEY (product_id) REFERENCES amazon_brazil.product(product_id),
	FOREIGN KEY (seller_id) REFERENCES amazon_brazil.seller(seller_id)
);


CREATE TABLE amazon_brazil.product(
    product_id VARCHAR primary key,
	product_category_name varchar,
	product_name_length int,
	product_description_length int,
	product_photo_qty int,
	product_weight_g int,
	product_length_cm int,
	product_height_cm int,
	product_width_cm int	
);


select * from amazon_brazil.customers;

select * from amazon_brazil.order_items;

select * from amazon_brazil.orders;

select * from amazon_brazil.payments;

select * from amazon_brazil.product;

select * from amazon_brazil.seller;

-- Analysis - I

/*
1) To simplify its financial reports, Amazon India needs to standardize payment values. 
Round the average payment values to integer (no decimal) for each payment type and display the results sorted in ascending order.

Output: payment_type, rounded_avg_payment
*/

select payment_type, round(avg(payment_value)) as rounded_avg_payment 
from amazon_brazil.payments
group by payment_type
order by rounded_avg_payment desc;


/*
2) To refine its payment strategy, Amazon India wants to know the distribution of orders by payment type.
Calculate the percentage of total orders for each payment type, rounded to one decimal place, and display them in descending order

Output: payment_type, percentage_orders
*/

select payment_type, round(count(order_id)*100*1.0/(select count(*) from amazon_brazil.payments),1) as percentage_orders 
from amazon_brazil.payments
group by payment_type
order by percentage_orders desc;


/*
3) Amazon India seeks to create targeted promotions for products within specific price ranges. 
Identify all products priced between 100 and 500 BRL that contain the word 'Smart' in their name. 
Display these products, sorted by price in descending order.

Output: product_id, price
*/

select * from amazon_brazil.product where product_category_name like '%smart%';

select p.product_id, oi.price
from amazon_brazil.product p
join amazon_brazil.order_items oi
on p.product_id = oi.product_id
where oi.price between 100 and 500
and p.product_category_name like '%smart%'
order by oi.price desc;


/*
4) To identify seasonal sales patterns, Amazon India needs to focus on the most successful months. 
Determine the top 3 months with the highest total sales value, rounded to the nearest integer.

Output: month, total_sales
*/

select TO_CHAR(o.order_delivered_customer_date, 'Month') as month,
round(SUM(oi.price)) as total_sales
from amazon_brazil.order_items oi
join amazon_brazil.orders o
on oi.order_id = o.order_id
where o.order_status = 'delivered'
group by month
order by total_sales desc
limit 3;


/*
5) Amazon India is interested in product categories with significant price variations. 
Find categories where the difference between the maximum and minimum product prices is greater than 500 BRL.

Output: product_category_name, price_difference
*/

select p.product_category_name, max(oi.price) - min(oi.price) as price_difference 
from amazon_brazil.order_items oi
join amazon_brazil.product p
on oi.product_id = p.product_id
group by p.product_category_name
having max(oi.price) - min(oi.price) > 500
order by price_difference desc;


/*
6) To enhance the customer experience, Amazon India wants to find which payment types have the most consistent transaction amounts. 
Identify the payment types with the least variance in transaction amounts, sorting by the smallest standard deviation first.

Output: payment_type, std_deviation
*/

select payment_type, round(stddev(payment_value),2) as std_deviation
from amazon_brazil.payments
group by payment_type
order by std_deviation;


/*
7) Amazon India wants to identify products that may have incomplete name in order to fix it from their end. 
Retrieve the list of products where the product category name is missing or contains only a single character.

Output: product_id, product_category_name
*/

select product_id, product_category_name 
from amazon_brazil.product
where product_category_name like '_'

union all

select product_id, product_category_name 
from amazon_brazil.product
where product_category_name is null;




-- Analysis - II

/*
1) Amazon India wants to understand which payment types are most popular across different order value segments (e.g., low, medium, high). 
Segment order values into three ranges: orders less than 200 BRL, between 200 and 1000 BRL, and over 1000 BRL. 
Calculate the count of each payment type within these ranges and display the results in descending order of count

Output: order_value_segment, payment_type, count
*/


SELECT 
    CASE 
        WHEN payment_value < 200 THEN 'low'
        WHEN payment_value BETWEEN 200 AND 1000 THEN 'medium'
        WHEN payment_value > 1000 THEN 'high'
    END AS order_value_segment,
    payment_type, 
    COUNT(*) 
FROM amazon_brazil.payments
GROUP BY order_value_segment, payment_type
order by count(*) desc ;


/*
2) Amazon India wants to analyse the price range and average price for each product category. 
Calculate the minimum, maximum, and average price for each category, and list them in descending order by the average price.

Output: product_category_name, min_price, max_price, avg_price
*/

select p.product_category_name, min(oi.price) as min_price, max(oi.price) as max_price, round(avg(oi.price),2) as avg_price
from amazon_brazil.order_items oi
join amazon_brazil.product p
on oi.product_id = p.product_id
group by p.product_category_name
order by avg_price desc;


/*
3) Amazon India wants to identify the customers who have placed multiple orders over time. 
Find all customers with more than one order, and display their customer unique IDs along with the total number of orders 
they have placed.

Output: customer_unique_id, total_orders
*/

select c.customer_unique_id, count(o.customer_id) as total_orders
from amazon_brazil.orders o
join amazon_brazil.customers c
on o.customer_id  = c.customer_id
group by c.customer_unique_id
having count(o.customer_id) > 1
order by total_orders desc;


/*
4) Amazon India wants to categorize customers into different types 
('New – order qty. = 1' ;  'Returning' –order qty. 2 to 4;  'Loyal' – order qty. >4) based on their purchase history. 
Use a temporary table to define these categories and join it with the customers table to update and display the customer types.

Output: customer_id, customer_type
*/

with temp_table as (select customer_id, count(*) as order_count from amazon_brazil.orders group by customer_id)

select c.customer_id,
case
when t.order_count = 1 then 'New'
when t.order_count between 2 and 4 then 'Returning'
when t.order_count > 4 then 'Loyal' end as customer_type
from amazon_brazil.customers c
join temp_table t
on c.customer_id = t.customer_id
order by customer_type desc;


/*
5) Amazon India wants to know which product categories generate the most revenue. 
Use joins between the tables to calculate the total revenue for each product category. 
Display the top 5 categories.

Output: product_category_name, total_revenue
*/

select p.product_category_name, sum(oi.price) as total_revenue
from amazon_brazil.order_items oi
join amazon_brazil.product p
on oi.product_id = p.product_id
group by p.product_category_name
order by total_revenue desc
limit 5;




-- Analysis - III


/*
1) The marketing team wants to compare the total sales between different seasons. 
Use a subquery to calculate total sales for each season (Spring, Summer, Autumn, Winter) based on order purchase dates, 
and display the results. 
Spring is in the months of March, April and May. 
Summer is from June to August,
Autumn is between September and November 
and rest months are Winter. 

Output: season, total_sales
*/

with temp_table as (select order_id, case 
when cast(to_char(order_purchase_timestamp, 'mm') as integer) between 3 and 5 then 'Spring'
when cast(to_char(order_purchase_timestamp, 'mm') as integer) between 6 and 8 then 'Summer'
when cast(to_char(order_purchase_timestamp, 'mm') as integer) between 9 and 11 then 'Autum'
else 'Winter' end as season
from amazon_brazil.orders)

select t.season, sum(oi.price) as total_sales
from amazon_brazil.order_items oi
join temp_table t
on oi.order_id = t.order_id
group by t.season;


/*
2) The inventory team is interested in identifying products that have sales volumes above the overall average. 
Write a query that uses a subquery to filter products with a total quantity sold above the average quantity.

Output: product_id, total_quantity_sold
*/

select product_id, count(product_id) as total_quantity_sold 
from amazon_brazil.order_items
group by product_id
having 
count(product_id) > (select round(count(*)*1.0/count(distinct product_id),2) from amazon_brazil.order_items)
order by total_quantity_sold desc;


/*
3) To understand seasonal sales patterns, the finance team is analysing the monthly revenue trends over the past year (year 2018). 
Run a query to calculate total revenue generated each month and identify periods of peak and low sales. 
Export the data to Excel and create a graph to visually represent revenue changes across the months. 

Output: month, total_revenue
*/

select TO_CHAR(o.order_delivered_customer_date, 'Month') as month,
round(SUM(oi.price)) as total_revenue
from amazon_brazil.order_items oi
join amazon_brazil.orders o
on oi.order_id = o.order_id
where o.order_status = 'delivered' and TO_CHAR(o.order_delivered_customer_date, 'yyyy') = '2018'
group by month
order by total_revenue desc;


/*
4) A loyalty program is being designed  for Amazon India. 
Create a segmentation based on purchase frequency: ‘Occasional’ for customers with 1-2 orders, ‘Regular’ for 3-5 orders, 
and ‘Loyal’ for more than 5 orders. 
Use a CTE to classify customers and their count and generate a chart in Excel to show the proportion of each segment.

Output: customer_type, count
*/

with temp_table as 
(select customer_id, 
case
when count(customer_id) between 1 and 2 then 'Occasional'
when count(customer_id) between 3 and 5 then 'Regular'
when count(customer_id) > 5 then 'Loyal' end as customer_type
from amazon_brazil.orders 
group by customer_id)

select t.customer_type, count(*) as "count"
from temp_table t
group by t.customer_type
order by "count" desc;


/*
5) Amazon wants to identify high-value customers to target for an exclusive rewards program. 
You are required to rank customers based on their average order value (avg_order_value) to find the top 20 customers.

Output: customer_id, avg_order_value, and customer_rank
*/

select o.customer_id, round(avg(oi.price),2) as avg_order_value,
dense_rank() over (order by round(avg(oi.price),2) desc) as customer_rank
from amazon_brazil.order_items oi
join amazon_brazil.orders o
on oi.order_id = o.order_id
group by o.customer_id
order by avg_order_value desc
limit 20;


/*
6) Amazon wants to analyze sales growth trends for its key products over their lifecycle. 
Calculate monthly cumulative sales for each product from the date of its first sale. 
Use a recursive CTE to compute the cumulative sales (total_sales) for each product month by month.

Output: product_id, sale_month, and total_sales
*/




/*
7) To understand how different payment methods affect monthly sales growth, Amazon wants to compute the total sales for 
each payment method and calculate the month-over-month growth rate for the past year (year 2018). 
Write query to first calculate total monthly sales for each payment method, then compute the percentage change from the 
previous month.

Output: payment_type, sale_month, monthly_total, monthly_change.
*/

WITH monthly_sales AS (
    SELECT
        payment_type,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS sale_month,
        SUM(p.payment_value) AS monthly_total
    FROM
        amazon_brazil.orders o
        JOIN amazon_brazil.payments p ON o.order_id = p.order_id
    WHERE
        o.order_purchase_timestamp >= '2018-01-01'
        AND o.order_purchase_timestamp < '2018-12-31'
    GROUP BY
        payment_type, sale_month
),
monthly_growth AS (
    SELECT
        payment_type,
        sale_month,
        monthly_total,
        LAG(monthly_total) OVER (PARTITION BY payment_type ORDER BY sale_month) AS previous_month_total
    FROM
        monthly_sales
)
SELECT
    payment_type,
    sale_month,
    monthly_total,
    CASE
        WHEN previous_month_total IS NULL OR previous_month_total = 0 THEN NULL
        ELSE round((monthly_total - previous_month_total) / previous_month_total * 100,3)
    END AS monthly_change
FROM
    monthly_growth
ORDER BY
    payment_type, sale_month;





