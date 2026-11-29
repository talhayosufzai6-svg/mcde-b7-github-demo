
NAME : MUHAMMAD TALHA
Assignment : SQL Assessment Paper: BikeStores (Basic to Advanced)
Roll number: 884628



--Section A: Basic (20 marks)
--Q1. Holiday catalog shortlist (6 marks)
1) The merchandising team wants a shortlist from production.products.
Return product_name, model_year and list_price for products that
meet all of these conditions: model year 2017 or 2018,
price between 500 and 2,000 (inclusive), and the name does not 
contain the word Frame.

SELECT model_year,
       list_price,
       product_id,
       product_name
FROM production.products 
where model_year IN (2017, 2018)
AND list_price BETWEEN 500 and 2000
AND product_name NOT LIKE '%Frame%';
--
Sort by price, highest first, and return only rows 11 to 20 (page 2 of 10 rows each). Use OFFSET ... FETCH. (2)
Explain why ORDER BY is mandatory when paginating.
--

SELECT product_name, model_year, list_price
FROM production.products
WHERE model_year IN (2017, 2018)
  AND list_price BETWEEN 500 AND 2000
  AND product_name NOT LIKE '%Frame%'
ORDER BY list_price DESC
OFFSET 10 ROWS
FETCH NEXT 10 ROWS ONLY;

Q2) List order_id, order_date, required_date and order_status for every order that has not shipped yet and is either Pending or Processing. Show the oldest orders first.

SELECT order_id, order_date, required_date, order_status
FROM sales.orders
WHERE shipped_date IS NULL
  AND order_status IN (1, 2)
ORDER BY order_date ASC;

(3)A colleague wrote the query below to find Pending or Processing orders from store 1 only.
State what it actually returns, and rewrite it correctly.

SELECT order_id, store_id, order_status
FROM sales.orders
WHERE order_status IN (1, 2)
  AND store_id = 1;

(2)SELECT order_id, store_id, order_status
FROM sales.orders
WHERE order_status = 1 OR order_status = 2 AND store_id = 1;
Why does WHERE shipped_date = NULL return zero rows without raising an error? 

SELECT order_id, order_date, shipped_date
FROM sales.orders
WHERE shipped_date IS NULL;

--. Subqueries (10 marks)
Using a correlated subquery, list products whose list_price is higher than the average price of their own category. Return product_name, category_name, list_price and the category average.

SELECT p.product_name,
       c.category_name,
       p.list_price,
       (SELECT AVG(p2.list_price)
        FROM production.products p2
        WHERE p2.category_id = p.category_id) AS category_avg_price
FROM production.products p
JOIN production.categories c
  ON c.category_id = p.category_id
WHERE p.list_price > (SELECT AVG(p2.list_price)
                      FROM production.products p2
                      WHERE p2.category_id = p.category_id);

(4)Using NOT EXISTS, list customers (customer_id, first_name, last_name, state) who have never placed an order.

SELECT c.customer_id, c.first_name, c.last_name, c.state
FROM sales.customers c
WHERE NOT EXISTS (SELECT 1
                  FROM sales.orders o
                  WHERE o.customer_id = c.customer_id);

(3)A teammate rewrites part 2 using NOT IN (SELECT customer_id FROM sales.orders). Explain the condition under which that version silently returns zero rows, and why NOT EXISTS is safe. (3

SELECT customer_id, first_name, last_name, state
FROM sales.customers
WHERE customer_id NOT IN (SELECT customer_id FROM sales.orders);

--eusable view and CTE analysis (10 marks)
Create a view sales.vw_order_line_revenue with one row per order line: order_id, order_date, order_status, store_id, staff_id, product_id, quantity and line_revenue.

CREATE VIEW sales.vw_order_line_revenue
AS
SELECT o.order_id,
       o.order_date,
       o.order_status,
       o.store_id,
       o.staff_id,
       oi.product_id,
       oi.quantity,
       oi.quantity * oi.list_price * (1 - oi.discount) AS line_revenue
FROM sales.orders o
JOIN sales.order_items oi
  ON oi.order_id = o.order_id;

(3)Using one or more CTEs that read from the view, find every staff member whose total net revenue on completed orders is above the average total across all staff who made sales. Return staff_name, store_name, total_revenue and avg_staff_revenue.

WITH staff_revenue AS (
    SELECT staff_id,
           SUM(line_revenue) AS total_revenue
    FROM sales.vw_order_line_revenue
    WHERE order_status = 4          -- completed orders only
    GROUP BY staff_id
),
avg_revenue AS (
    SELECT AVG(total_revenue) AS avg_staff_revenue
    FROM staff_revenue
)
SELECT CONCAT(st.first_name, ' ', st.last_name) AS staff_name,
       sh.store_name,
       sr.total_revenue,
       ar.avg_staff_revenue
FROM staff_revenue sr
CROSS JOIN avg_revenue ar
JOIN sales.staffs st
  ON st.staff_id = sr.staff_id
JOIN sales.stores sh
  ON sh.store_id = st.store_id
WHERE sr.total_revenue > ar.avg_staff_revenue
ORDER BY sr.total_revenue DESC;

(5)Give two reasons a team would create this view instead of copying the revenue formula into every report, and one limitation of a standard (non-indexed) view. (2)

 view se coplexity kam ho jati hai or query secure hoti hai hmy asani rehti h view se query run krny mai.

--ection C: Advanced (40 marks)
Q8. Top sellers within each category (12 marks)
Calculate total net revenue per product on completed orders. Then, using a window function, return the top 3 products by revenue within each category. Return category_name, product_name, product_revenue and rank_in_category.

WITH product_revenue AS (
    SELECT v.product_id,
           SUM(v.line_revenue) AS product_revenue
    FROM sales.vw_order_line_revenue v
    WHERE v.order_status = 4              -- completed orders only
    GROUP BY v.product_id
),
ranked AS (
    SELECT c.category_name,
           p.product_name,
           pr.product_revenue,
           RANK() OVER (PARTITION BY c.category_id
                        ORDER BY pr.product_revenue DESC) AS rank_in_category
    FROM product_revenue pr
    JOIN production.products p
      ON p.product_id = pr.product_id
    JOIN production.categories c
      ON c.category_id = p.category_id
)
SELECT category_name, product_name, product_revenue, rank_in_category
FROM ranked
WHERE rank_in_category <= 3
ORDER BY category_name, rank_in_category;

(6)If two products tie for 3rd place, both must appear. Justify your choice between ROW_NUMBER, RANK and DENSE_RANK, and state what each would return for revenues 900, 800, 800, 700. (3)
Add a column pct_of_category showing each product's share of its category's total revenue, as a percentage with 2 decimals, without using a second join or subquery. (3)

WITH product_revenue AS (
    SELECT v.product_id,
           SUM(v.line_revenue) AS product_revenue
    FROM sales.vw_order_line_revenue v
    WHERE v.order_status = 4
    GROUP BY v.product_id
),
ranked AS (
    SELECT c.category_name,
           p.product_name,
           pr.product_revenue,
           RANK() OVER (PARTITION BY c.category_id
                        ORDER BY pr.product_revenue DESC) AS rank_in_category,
           CAST(100.0 * pr.product_revenue
                / SUM(pr.product_revenue) OVER (PARTITION BY c.category_id)
                AS DECIMAL(5,2)) AS pct_of_category
    FROM product_revenue pr
    JOIN production.products p
      ON p.product_id = pr.product_id
    JOIN production.categories c
      ON c.category_id = p.category_id
)
SELECT category_name, product_name, product_revenue,
       rank_in_category, pct_of_category
FROM ranked
WHERE rank_in_category <= 3
ORDER BY category_name, rank_in_category;

Q10. Stored procedure and indexing (15 marks)
Create a stored procedure sales.usp_store_sales_report with parameters @store_id INT, @start_date DATE and @end_date DATE. It returns one row per day: order_date, order_count and net_revenue, for completed orders of that store in the date range. (5)

CREATE PROCEDURE sales.usp_store_sales_report
    @store_id   INT,
    @start_date DATE,
    @end_date   DATE
AS
BEGIN
    SET NOCOUNT ON;

    SELECT v.order_date,
           COUNT(DISTINCT v.order_id) AS order_count,
           SUM(v.line_revenue)        AS net_revenue
    FROM sales.vw_order_line_revenue v
    WHERE v.store_id = @store_id
      AND v.order_status = 4
      AND v.order_date BETWEEN @start_date AND @end_date
    GROUP BY v.order_date
    ORDER BY v.order_date;
END;
GO
--RUN
EXEC sales.usp_store_sales_report
     @store_id = 1,
     @start_date = '2017-01-01',
     @end_date = '2017-12-31';