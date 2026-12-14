	-- the project database
	CREATE DATABASE online_retail_db;
	-- select the project database 
	USE online_retail_db;

	SELECT DATABASE(); -- To check which db selected
	-- creation of tables 
	CREATE TABLE Customer (
		CustomerID INT PRIMARY KEY,
		Country VARCHAR(100)
	);
	CREATE TABLE Invoice (
		InvoiceNo VARCHAR(20) PRIMARY KEY,
		InvoiceDate DATETIME,
		CustomerID INT,

		FOREIGN KEY (CustomerID)
		REFERENCES Customer(CustomerID)
	);
	CREATE TABLE Product (
		StockCode VARCHAR(30) PRIMARY KEY,
		Description VARCHAR(255)
	);
	CREATE TABLE Invoice_Item (
		InvoiceItemID INT AUTO_INCREMENT PRIMARY KEY,
		InvoiceNo VARCHAR(20),
		StockCode VARCHAR(30),
		Quantity INT,
		UnitPrice DECIMAL(10,2),

		FOREIGN KEY (InvoiceNo)
		REFERENCES Invoice(InvoiceNo),

		FOREIGN KEY (StockCode)
		REFERENCES Product(StockCode)
	);
	-- list all tables available in the selected database.
	SHOW TABLES;

	DESC Customer;
	DESC Invoice;
	DESC Product;
	DESCRIBE Invoice_Item;
	-- create the staging table for the original csv data
	CREATE TABLE Retail_Staging (
		InvoiceNo VARCHAR(20),
		StockCode VARCHAR(30),
		Description VARCHAR(255),
		Quantity INT,
		InvoiceDate DATETIME,
		UnitPrice DECIMAL(10,2),
		CustomerID INT,
		Country VARCHAR(100)
	);

	SELECT COUNT(*) AS Total_Rows
	FROM retail_staging;

	SELECT *
	FROM retail_staging
	LIMIT 10;
	SELECT *
	FROM retail_staging
	ORDER BY InvoiceDate DESC
	LIMIT 10;
	SELECT COUNT(*) AS Total_Rows
	FROM retail_staging;

	SELECT COUNT(*) FROM Customer;
	SELECT COUNT(*) FROM Invoice;
	SELECT COUNT(*) FROM Product;
	SELECT COUNT(*) FROM Invoice_Item;

	INSERT INTO Customer (CustomerID, Country)
	SELECT
		CustomerID,
		MAX(Country)
	FROM Retail_Staging
	WHERE CustomerID IS NOT NULL
	GROUP BY CustomerID;

	INSERT INTO Product (StockCode, Description)
	SELECT
		StockCode,
		MAX(Description)
	FROM Retail_Staging
	WHERE StockCode IS NOT NULL
	GROUP BY StockCode;

	INSERT INTO Invoice (InvoiceNo, InvoiceDate, CustomerID)
	SELECT
		InvoiceNo,
		MAX(STR_TO_DATE(
			InvoiceDate,
			'%m/%d/%Y %H:%i'
		)),
		MAX(CustomerID)
	FROM Retail_Staging
	WHERE InvoiceNo IS NOT NULL
	GROUP BY InvoiceNo;

	INSERT INTO Invoice_Item
		(InvoiceNo, StockCode, Quantity, UnitPrice)
	SELECT
		InvoiceNo,
		StockCode,
		Quantity,
		UnitPrice
	FROM Retail_Staging
	WHERE InvoiceNo IS NOT NULL
	  AND StockCode IS NOT NULL;
	  
	SELECT 'Customer' AS Table_Name, COUNT(*) AS Total
	FROM Customer
	UNION ALL
	SELECT 'Invoice', COUNT(*)
	FROM Invoice
	UNION ALL
	SELECT 'Product', COUNT(*)
	FROM Product
	UNION ALL
	SELECT 'Invoice_Item', COUNT(*)
	FROM Invoice_Item;


	SELECT
		C.CustomerID,
		C.Country,
		I.InvoiceNo,
		I.InvoiceDate,
		P.Description,
		II.Quantity,
		II.UnitPrice,
		(II.Quantity * II.UnitPrice) AS Revenue
	FROM Customer C
	INNER JOIN Invoice I
		ON C.CustomerID = I.CustomerID
	INNER JOIN Invoice_Item II
		ON I.InvoiceNo = II.InvoiceNo
	INNER JOIN Product P
		ON II.StockCode = P.StockCode
	LIMIT 20;

	SELECT
		(SELECT COUNT(*) FROM Retail_Staging)
			AS Staging_Rows,
		(SELECT COUNT(*) FROM Invoice_Item)
			AS Invoice_Item_Rows;
			
	SELECT
		InvoiceNo,
		StockCode,
		Quantity,
		UnitPrice,
		COUNT(*) AS Duplicate_Count
	FROM Invoice_Item
	GROUP BY
		InvoiceNo,
		StockCode,
		Quantity,
		UnitPrice
	HAVING COUNT(*) > 1;

	SELECT COUNT(*) AS Joined_Rows
	FROM Customer C
	INNER JOIN Invoice I
		ON C.CustomerID = I.CustomerID
	INNER JOIN Invoice_Item II
		ON I.InvoiceNo = II.InvoiceNo
	INNER JOIN Product P
		ON II.StockCode = P.StockCode;

	-- question 01: how many records are currently available in the staging table?
	select count(*) as total_staging_rows
	from retail_staging;
	-- question 02: how many unique customers, invoices, products, and invoice items are present?
	select 'customer' as table_name, count(*) as total_rows from customer
	union all
	select 'invoice', count(*) from invoice
	union all
	select 'product', count(*) from product
	union all
	select 'invoice_item', count(*) from invoice_item;
	-- question 03: what are the first and last transaction dates in the imported dataset?
	select
		min(invoicedate) as first_transaction,
		max(invoicedate) as last_transaction
	from invoice;

	-- question 04: what are the total gross sales revenue and total units sold?
	select
		round(sum(ii.quantity * ii.unitprice), 2) as total_revenue,
		sum(ii.quantity) as total_units_sold
	from invoice_item ii
	inner join invoice i on ii.invoiceno = i.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0;
	  
	-- question 05: what is the total number of sales invoices, excluding cancellations?
	select count(distinct invoiceno) as total_sales_invoices
	from invoice
	where invoiceno not like 'c%';

	-- question 06: which are the five bestselling products by total quantity sold?
	select
		p.stockcode,
		p.description,
		sum(ii.quantity) as total_quantity_sold
	from product p
	inner join invoice_item ii on p.stockcode = ii.stockcode
	inner join invoice i on ii.invoiceno = i.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	group by p.stockcode, p.description
	order by total_quantity_sold desc
	limit 5;

	-- question 07: which are the five products generating the highest revenue?
	select
		p.stockcode,
		p.description,
		round(sum(ii.quantity * ii.unitprice), 2) as total_revenue
	from product p
	inner join invoice_item ii on p.stockcode = ii.stockcode
	inner join invoice i on ii.invoiceno = i.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by p.stockcode, p.description
	order by total_revenue desc
	limit 5;

	-- question 08: who are the ten highest-spending customers?
	select
		c.customerid,
		c.country,
		round(sum(ii.quantity * ii.unitprice), 2) as total_spending
	from customer c
	inner join invoice i on c.customerid = i.customerid
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by c.customerid, c.country
	order by total_spending desc
	limit 10;

	-- question 09: which customers have placed more than one sales order (repeat customers)?
	select
		c.customerid,
		c.country,
		count(distinct i.invoiceno) as number_of_orders
	from customer c
	inner join invoice i on c.customerid = i.customerid
	where i.invoiceno not like 'c%'
	group by c.customerid, c.country
	having count(distinct i.invoiceno) > 1
	order by number_of_orders desc;

	-- question 10: are there customers who never placed an order?
	select
		c.customerid,
		c.country
	from customer c
	left join invoice i on c.customerid = i.customerid
	where i.invoiceno is null;

	-- question 11: which products have never been sold in a non-cancelled invoice?
	select
		p.stockcode,
		p.description
	from product p
	left join invoice_item ii on p.stockcode = ii.stockcode
	left join invoice i
		on ii.invoiceno = i.invoiceno
	   and i.invoiceno not like 'c%'
	where i.invoiceno is null;

	-- question 12: what is the revenue generated by each country?
	select
		c.country,
		round(sum(ii.quantity * ii.unitprice), 2) as country_revenue
	from customer c
	inner join invoice i on c.customerid = i.customerid
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by c.country
	order by country_revenue desc;

	-- question 13: how many customers belong to each country?
	select
		country,
		count(*) as total_customers
	from customer
	group by country
	order by total_customers desc;
	-- question 14: what is the monthly revenue?
	select
		date_format(i.invoicedate, '%y-%m') as sales_month,
		round(sum(ii.quantity * ii.unitprice), 2) as monthly_revenue
	from invoice i
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by date_format(i.invoicedate, '%y-%m')
	order by sales_month;

	-- question 15: what is the month-over-month revenue growth percentage?
	select
		current_month.sales_month,
		current_month.monthly_revenue,
		previous_month.monthly_revenue as previous_month_revenue,
		round(
			((current_month.monthly_revenue - previous_month.monthly_revenue)
			/ nullif(previous_month.monthly_revenue, 0)) * 100,
			2
		) as growth_percentage
	from
	(
		select
			date_format(i.invoicedate, '%y-%m') as sales_month,
			sum(ii.quantity * ii.unitprice) as monthly_revenue
		from invoice i
		inner join invoice_item ii on i.invoiceno = ii.invoiceno
		where i.invoiceno not like 'c%'
		  and ii.quantity > 0
		  and ii.unitprice > 0
		group by date_format(i.invoicedate, '%y-%m')
	) as current_month
	left join
	(
		select
			date_format(i.invoicedate, '%y-%m') as sales_month,
			sum(ii.quantity * ii.unitprice) as monthly_revenue
		from invoice i
		inner join invoice_item ii on i.invoiceno = ii.invoiceno
		where i.invoiceno not like 'c%'
		  and ii.quantity > 0
		  and ii.unitprice > 0
		group by date_format(i.invoicedate, '%y-%m')
	) as previous_month
		on previous_month.sales_month = date_format(
			str_to_date(concat(current_month.sales_month, '-01'), '%y-%m-%d') - interval 1 month,
			'%y-%m'
		)
	order by current_month.sales_month;

	-- question 16: what is the cumulative monthly revenue over time?
	select
		monthly_sales.sales_month,
		monthly_sales.monthly_revenue,
		(
			select sum(older_month.monthly_revenue)
			from
			(
				select
					date_format(i2.invoicedate, '%y-%m') as sales_month,
					sum(ii2.quantity * ii2.unitprice) as monthly_revenue
				from invoice i2
				inner join invoice_item ii2 on i2.invoiceno = ii2.invoiceno
				where i2.invoiceno not like 'c%'
				  and ii2.quantity > 0
				  and ii2.unitprice > 0
				group by date_format(i2.invoicedate, '%y-%m')
			) as older_month
			where older_month.sales_month <= monthly_sales.sales_month
		) as cumulative_revenue
	from
	(
		select
			date_format(i.invoicedate, '%y-%m') as sales_month,
			sum(ii.quantity * ii.unitprice) as monthly_revenue
		from invoice i
		inner join invoice_item ii on i.invoiceno = ii.invoiceno
		where i.invoiceno not like 'c%'
		  and ii.quantity > 0
		  and ii.unitprice > 0
		group by date_format(i.invoicedate, '%y-%m')
	) as monthly_sales
	order by monthly_sales.sales_month;

	-- question 17: how can customers be segmented based on their total spending?
	select
		customer_spending.customerid,
		customer_spending.country,
		customer_spending.total_spending,
		case
			when customer_spending.total_spending >= 1000 then 'high value'
			when customer_spending.total_spending >= 250 then 'medium value'
			else 'low value'
		end as customer_segment
	from
	(
		select
			c.customerid,
			c.country,
			sum(ii.quantity * ii.unitprice) as total_spending
		from customer c
		inner join invoice i on c.customerid = i.customerid
		inner join invoice_item ii on i.invoiceno = ii.invoiceno
		where i.invoiceno not like 'c%'
		  and ii.quantity > 0
		  and ii.unitprice > 0
		group by c.customerid, c.country
	) as customer_spending
	order by customer_spending.total_spending desc;

	-- question 18: how many customers fall into each spending segment?
	select
		spending_segments.customer_segment,
		count(*) as number_of_customers
	from
	(
		select
			c.customerid,
			case
				when sum(ii.quantity * ii.unitprice) >= 1000 then 'high value'
				when sum(ii.quantity * ii.unitprice) >= 250 then 'medium value'
				else 'low value'
			end as customer_segment
		from customer c
		inner join invoice i on c.customerid = i.customerid
		inner join invoice_item ii on i.invoiceno = ii.invoiceno
		where i.invoiceno not like 'c%'
		  and ii.quantity > 0
		  and ii.unitprice > 0
		group by c.customerid
	) as spending_segments
	group by spending_segments.customer_segment;

	-- question 19: what is the average order value for each customer?
	select
		c.customerid,
		round(avg(order_totals.order_value), 2) as average_order_value
	from customer c
	inner join
	(
		select
			i.invoiceno,
			i.customerid,
			sum(ii.quantity * ii.unitprice) as order_value
		from invoice i
		inner join invoice_item ii on i.invoiceno = ii.invoiceno
		where i.invoiceno not like 'c%'
		  and ii.quantity > 0
		  and ii.unitprice > 0
		group by i.invoiceno, i.customerid
	) as order_totals on c.customerid = order_totals.customerid
	group by c.customerid
	order by average_order_value desc;

	-- question 20: which invoices have the highest total value?
	select
		i.invoiceno,
		i.invoicedate,
		i.customerid,
		round(sum(ii.quantity * ii.unitprice), 2) as invoice_total
	from invoice i
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by i.invoiceno, i.invoicedate, i.customerid
	order by invoice_total desc
	limit 10;
	-- question 21: which products have an average selling price greater than 5?
	select
		p.stockcode,
		p.description,
		round(avg(ii.unitprice), 2) as average_unit_price
	from product p
	inner join invoice_item ii on p.stockcode = ii.stockcode
	inner join invoice i on ii.invoiceno = i.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by p.stockcode, p.description
	having avg(ii.unitprice) > 5
	order by average_unit_price desc;

	-- question 22: which products have low sales volume (fewer than 10 units sold)?
	select
		p.stockcode,
		p.description,
		sum(ii.quantity) as total_quantity_sold
	from product p
	inner join invoice_item ii on p.stockcode = ii.stockcode
	inner join invoice i on ii.invoiceno = i.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	group by p.stockcode, p.description
	having sum(ii.quantity) < 10
	order by total_quantity_sold;
	-- question 23: which transactions contain a cancellation invoice?
	select
		i.invoiceno,
		i.invoicedate,
		ii.stockcode,
		ii.quantity,
		ii.unitprice
	from invoice i
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno like 'c%'
	order by i.invoicedate;

	-- question 24: what is the total value of cancelled or returned items?
	select
		round(sum(abs(ii.quantity * ii.unitprice)), 2) as cancellation_value
	from invoice i
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno like 'c%'
	   or ii.quantity < 0;

	-- question 25: which countries have generated more than 500 in revenue?
	select
		c.country,
		round(sum(ii.quantity * ii.unitprice), 2) as country_revenue
	from customer c
	inner join invoice i on c.customerid = i.customerid
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by c.country
	having sum(ii.quantity * ii.unitprice) > 500
	order by country_revenue desc;
	-- question 26: which customers made purchases between 100 and 500 in total?
	select
		c.customerid,
		c.country,
		round(sum(ii.quantity * ii.unitprice), 2) as total_spending
	from customer c
	inner join invoice i on c.customerid = i.customerid
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by c.customerid, c.country
	having sum(ii.quantity * ii.unitprice) between 100 and 500
	order by total_spending desc;

	-- question 27: which products have descriptions containing the word 'set'?
	select
		stockcode,
		description
	from product
	where description like '%set%'
	order by description;

	-- question 28: which invoices were placed during december 2010?
	select
		invoiceno,
		invoicedate,
		customerid
	from invoice
	where invoicedate between '2010-12-01 00:00:00' and '2010-12-31 23:59:59'
	order by invoicedate;

	-- question 29: what are the minimum, maximum, and average unit prices of sold products?
	select
		min(unitprice) as minimum_unit_price,
		max(unitprice) as maximum_unit_price,
		round(avg(unitprice), 2) as average_unit_price
	from invoice_item
	where quantity > 0
	  and unitprice > 0;

	-- question 30: which customers have placed orders from the united kingdom?
	select
		c.customerid,
		c.country,
		i.invoiceno,
		i.invoicedate
	from customer c
	inner join invoice i on c.customerid = i.customerid
	where c.country in ('united kingdom')
	order by i.invoicedate;

	-- question 31: what is the total revenue generated by each product description containing 'heart'?
	select
		p.stockcode,
		p.description,
		round(sum(ii.quantity * ii.unitprice), 2) as product_revenue
	from product p
	inner join invoice_item ii on p.stockcode = ii.stockcode
	inner join invoice i on ii.invoiceno = i.invoiceno
	where p.description like '%heart%'
	  and i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by p.stockcode, p.description
	order by product_revenue desc;

	-- question 32: what is the number of orders and total revenue for each customer country?
	select
		c.country,
		count(distinct i.invoiceno) as total_orders,
		round(sum(ii.quantity * ii.unitprice), 2) as total_revenue
	from customer c
	inner join invoice i on c.customerid = i.customerid
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by c.country
	order by total_revenue desc;

	-- question 33: which customers have an average spending per order greater than 200?
	select
		c.customerid,
		round(avg(order_values.order_total), 2) as average_order_value
	from customer c
	inner join
	(
		select
			i.invoiceno,
			i.customerid,
			sum(ii.quantity * ii.unitprice) as order_total
		from invoice i
		inner join invoice_item ii on i.invoiceno = ii.invoiceno
		where i.invoiceno not like 'c%'
		  and ii.quantity > 0
		  and ii.unitprice > 0
		group by i.invoiceno, i.customerid
	) as order_values on c.customerid = order_values.customerid
	group by c.customerid
	having avg(order_values.order_total) > 200
	order by average_order_value desc;

	-- question 34: what is the total quantity and revenue for each invoice?
	select
		i.invoiceno,
		sum(ii.quantity) as total_quantity,
		round(sum(ii.quantity * ii.unitprice), 2) as invoice_revenue
	from invoice i
	inner join invoice_item ii on i.invoiceno = ii.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by i.invoiceno
	order by invoice_revenue desc;

	-- question 35: which products have a total revenue between 100 and 1000?
	select
		p.stockcode,
		p.description,
		round(sum(ii.quantity * ii.unitprice), 2) as product_revenue
	from product p
	inner join invoice_item ii on p.stockcode = ii.stockcode
	inner join invoice i on ii.invoiceno = i.invoiceno
	where i.invoiceno not like 'c%'
	  and ii.quantity > 0
	  and ii.unitprice > 0
	group by p.stockcode, p.description
	having sum(ii.quantity * ii.unitprice) between 100 and 1000
	order by product_revenue desc;
