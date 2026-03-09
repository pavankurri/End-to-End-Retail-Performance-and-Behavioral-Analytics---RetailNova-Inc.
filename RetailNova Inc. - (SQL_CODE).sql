USE Project 
SELECT * FROM Customers
SELECT * FROM Products
SELECT * FROM Returns            
SELECT * FROM Sales
SELECT * FROM Stores

--1.total revenue generated in the last 12 months
SELECT * FROM Sales

SELECT SUM(QUANTITY * UNIT_PRICE) AS Last_12_Months_Total_Revenue FROM SALES
WHERE order_date >= DATEADD(MONTH, -12, GETDATE())


-- 2.top 5 best-selling products by quantity
SELECT * FROM Products
SELECT * FROM Sales

SELECT TOP 5 P.product_name,SUM(quantity) AS total_quantity FROM Products P 
JOIN Sales S ON P.product_id = S.product_id
GROUP BY P.product_name
ORDER BY Total_Quantity DESC;


--3.customers from each region
SELECT * FROM Customers

SELECT region, COUNT(*) AS total_customers FROM Customers
GROUP BY region
ORDER BY total_customers DESC
OFFSET 0 ROWS


--4.store has the highest profit in past year
SELECT * FROM Sales
SELECT * FROM Products
SELECT * FROM Stores

SELECT St.store_name,SUM((S.unit_price * (1 - S.discount_pct) - P.cost_price)* S.quantity) AS total_profit
FROM Sales S
JOIN Products P 
ON S.product_id = P.product_id
JOIN Stores St 
ON S.store_id = St.store_id
WHERE S.order_date >= DATEADD(YEAR, -1, GETDATE())
GROUP BY St.store_name
ORDER BY total_profit DESC
OFFSET 0 ROWS



--5.return rate by product category
SELECT * FROM Sales
SELECT * FROM Products
SELECT * FROM Returns

SELECT P.category,SUM(S.quantity) AS total_sold_quantity,
SUM(CASE 
       WHEN R.return_id IS NOT NULL 
       THEN S.quantity 
       ELSE 0 
    END) AS total_returned_quantity,
ROUND(
 SUM(CASE 
       WHEN R.return_id IS NOT NULL 
       THEN S.quantity 
       ELSE 0 
    END) * 100.0 
    / SUM(S.quantity),2) AS return_rate_pct FROM Sales S
JOIN Products P 
 ON S.product_id = P.product_id
LEFT JOIN Returns R 
 ON S.order_id = R.order_id
GROUP BY P.category
ORDER BY return_rate_pct DESC
OFFSET 0 ROWS


--6.average revenue per customer by age group
SELECT * FROM Customers
SELECT * FROM Sales

SELECT CONCAT(C.first_name,' ',C.last_name)AS Customer_name,
C.age,
SUM(S.unit_price * S.quantity)*1.0/SUM(S.quantity)AS Average_revenue 
from Customers C JOIN Sales S 
 ON C.customer_id = S.customer_id
GROUP BY c.age,c.first_name,c.last_name
ORDER BY Average_revenue DESC
OFFSET 0 ROWS


--7.Which sales channel (Online vs In-Store) is more profitable on average
SELECT * FROM Sales
SELECT * FROM Products

SELECT S.sales_channel,
SUM((S.unit_price * (1 - S.discount_pct) - P.cost_price) * S.quantity) * 1.0 
    / COUNT(DISTINCT S.order_id) AS avg_profit_per_order
FROM Sales S JOIN Products P 
 ON S.product_id = P.product_id
GROUP BY S.sales_channel
ORDER BY avg_profit_per_order DESC
OFFSET 0 ROWS


--8.monthly profit changed over the last 2 years by region
SELECT * FROM Sales
SELECT * FROM Products
SELECT * FROM Stores

SELECT 
St.region,YEAR(S.order_date) AS year,MONTH(S.order_date) AS month,
SUM((S.unit_price * (1 - S.discount_pct) - P.cost_price) * S.quantity) AS monthly_profit
FROM Sales S JOIN Products P 
 ON S.product_id = P.product_id
JOIN Stores St 
 ON S.store_id = St.store_id
WHERE S.order_date >= DATEADD(YEAR, -2, GETDATE())
GROUP BY St.region,YEAR(S.order_date),MONTH(S.order_date)
ORDER BY St.region, year,month
OFFSET 0 ROWS
  

--9.top 3 products with the highest return rate in each category
SELECT * FROM Products
SELECT * FROM Returns
SELECT * FROM Sales

WITH Product_Returns AS (
SELECT P.category,P.product_name,
    SUM(CASE 
            WHEN R.return_id IS NOT NULL 
            THEN S.quantity 
            ELSE 0 
        END) AS returned_qty,
    SUM(S.quantity) AS sold_qty,
    SUM(CASE 
            WHEN R.return_id IS NOT NULL 
            THEN S.quantity 
            ELSE 0 
        END) * 100.0 
        / SUM(S.quantity) AS return_rate_pct
 FROM Products P JOIN Sales S 
  ON P.product_id = S.product_id
 LEFT JOIN Returns R 
  ON S.order_id = R.order_id
 GROUP BY P.category,P.product_name
)
SELECT *
FROM (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY category 
               ORDER BY return_rate_pct DESC
           ) AS rank_in_category
    FROM Product_Returns
) ranked
WHERE rank_in_category <= 3
ORDER BY category, return_rate_pct DESC



--10.Which 5 customers have contributed the most to total profit, and what is their tenure with the company
SELECT * FROM Customers
SELECT * FROM Sales
SELECT * FROM Products

WITH Customer_Profit AS (
    SELECT 
        C.customer_id,CONCAT(C.first_name, ' ', C.last_name) AS customer_name,
        MIN(S.order_date) AS first_purchase_date,
        MAX(S.order_date) AS last_purchase_date,
        SUM((S.unit_price * (1 - S.discount_pct) - P.cost_price)* S.quantity) 
        AS total_profit
FROM Customers C JOIN Sales S
 ON C.customer_id = S.customer_id
JOIN Products P
 ON S.product_id = P.product_id
GROUP BY C.customer_id,C.first_name,C.last_name
)

SELECT TOP 5
    customer_name,total_profit,
    DATEDIFF(YEAR, first_purchase_date, GETDATE()) AS tenure_years,
    first_purchase_date,last_purchase_date
FROM Customer_Profit
ORDER BY total_profit DESC


