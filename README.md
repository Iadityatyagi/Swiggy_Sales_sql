# SWIGGY SALES ANALYSIS

 ## BUSINESS REQUIREMENTS
 ***Data Cleaning & Validation***

 The raw table swiggy_data contains food delivery records across states, cities, restaurants, categories, and dishes.
 
The first goal is to ensure data quality by performing:

***Null Check***

Identify missing values in:

State 

City 

Order_Date

Restaurant_Name

Location

Category

Dish_Name

Price_INR

Rating

Rating_Count


```sql
-- Checking for Null Values in the Swiggy Dataset
SELECT
SUM(CASE WHEN State IS NULL THEN 1 ELSE 0 END) AS null_state,
SUM(CASE WHEN City IS NULL THEN 1 ELSE 0 END) AS null_city,
SUM(CASE WHEN order_date IS NULL THEN 1 ELSE 0 END) AS null_order_date,
SUM(CASE WHEN restaurant_name IS NULL THEN 1 ELSE 0 END) AS null_restaurant_name,
SUM(CASE WHEN location IS NULL THEN 1 ELSE 0 END) AS null_location,
SUM(CASE WHEN category IS NULL THEN 1 ELSE 0 END) AS null_category,
SUM(CASE WHEN dish_name IS NULL THEN 1 ELSE 0 END) AS null_dish_name,
SUM(CASE WHEN price_inr IS NULL THEN 1 ELSE 0 END) AS null_priceinr,
SUM(CASE WHEN rating IS NULL THEN 1 ELSE 0 END) AS null_price,
SUM(CASE WHEN rating_count IS NULL THEN 1 ELSE 0 END) AS null_rating_count
FROM swiggy_data;
```





***Blank/Empty String Check***

Detect fields containing blank values that may cause inaccurate analysis.

```sql
-- Identifying blank or empty strings in key columns
SELECT * FROM swiggy_data
WHERE State = ' '
OR City = ' '
OR order_date = ' '
OR restaurant_name = ' '
OR location = ' ';
```


Duplicate Detection
Find duplicate rows using grouping on all business-critical columns.

```sql
--dupliactes detection
select 
state,city,order_date,restaurant_name,location,category,dish_name,price_inr,rating,rating_count,count(*) as cnt
from swiggy_data
group by state,city,order_date,restaurant_name,location,category,dish_name,price_inr,rating,rating_count
having count(*)>1
```



Duplicate Removal
Use ROW_NUMBER() to delete surplus duplicate rows while retaining one clean copy for each unique order.

```sql
--Delete duplicates from the table 
with cte as (
select * , 
row_number() over( partition by state,city,order_date,restaurant_name,location,category,dish_name,price_inr,
rating,rating_count 
order by (select null)
) as rn
from Swiggy_Data
)
delete from cte where rn>1
```






### Dimensional Modelling (Star Schema)

Dimensional modelling helps organize data in a way that makes analysis simple, consistent, and extremely efficient. Instead of keeping all information mixed in one large table, the Star Schema separates descriptive information into dimensions and keeps all measurable values in a central fact table. This structure reduces data duplication, improves clarity, and makes the entire dataset easier to understand. It also supports faster reporting because queries can access small, focused tables rather than scanning a single bulky dataset. Most analytics and BI tools are designed to work best with star schemas, so this approach ensures smooth dashboard creation, accurate aggregations, and reliable insights. Overall, dimensional modelling provides a clean, scalable, and performance-optimized foundation for any analytical system, regardless of the industry or data source.

To optimize analytics and reporting, build a Star Schema with the following dimension tables:

***dim_date*** → Year, Month, Quarter, Week

***dim_location*** → State, City, Location

***dim_restaurant*** → Restaurant_Name

***dim_category*** → Cuisine/Category

***dim_dish*** → Dish_Name


```sql
---creating schema 
--dimesion table 
---dateble 

---dim_date → Year, Month, Quarter, Week

Create table dim_date(
date_id int identity(1,1) primary key ,
full_date date,
year int , 
month int , 
month_name varchar(20),
quarter int, 
day int ,
week int , 
)
select * from dim_date

--- dim_location → State, City, Location
create table dim_location(
location_id int identity(1,1) primary key ,
state varchar(100),
city varchar(100),
location varchar(100)
)
select * from dim_location

--dim_restaurant → Restaurant_Name
create table dim_restaurant(
restaurant_id int primary key identity(1,1),
Restaurant_Name varchar(300)
)
select * from dim_restaurant

--dim_category → Cuisine/Category
create table dim_category(
category_id int primary key identity(1,1),
category varchar(200),
)
select * from  dim_category

---dim_dish → Dish_Name
create table dim_dish(
dish_id int primary key identity(1,1),
dish_name varchar(200)
)
select * from dim_dish
```

Central fact table:

***fact_swiggy_orders*** → Price_INR, Rating, Rating_Count, foreign keys to all dimensions

Populate each dimension with ***distinct** data from the cleaned source and load fact table with all keys resolved.


```sql
---fact_swiggy_orders → Price_INR, Rating, Rating_Count, foreign keys to all dimensions

create table fact_swiggy_table(
order_id int primary key identity (1,1),
price_inr decimal(10,2),
date_id int ,
rating decimal(4,2),
rating_count  int,
category int , 
location_id  int , 
restaurant_id int ,
category_id int ,
dish_id int ,

foreign key (date_id) references  dim_date(date_id),
foreign key (location_id) references dim_location (location_id),
foreign key (restaurant_id) references dim_restaurant (restaurant_id),
foreign key (category_id) references dim_category (category_id),
foreign key (dish_id) references dim_dish (dish_id),
)
select * from fact_swiggy_table
```


### insert values 

```sql
-----inseert data into tables 
---dateble 
select * from Swiggy_Data

select * from dim_date

insert into dim_date (full_date ,year  , month  ,month_name ,quarter , day  ,week )
select distinct 
order_date,
year(order_date),
month(order_date),
datename (month,order_date),
datepart(quarter,order_date),
day(order_date),
datepart(week,order_date)
from Swiggy_Data
where order_date is not null 

-----inseert data into tables 
---location 

insert into dim_location( state ,city , location)
select distinct 
state ,
city ,
location 
from Swiggy_Data

select * from dim_location

-----inseert data into tables 
---dim_restaurant 

insert into dim_restaurant (Restaurant_Name )
select distinct 
Restaurant_Name
from swiggy_data

select * from dim_restaurant

-----inseert data into tables 
---dim_category 

insert into dim_category (category)
select distinct 
category 
from swiggy_data

select * from dim_category

-----inseert data into tables 
---dim_dish 

insert into dim_dish (dish_name)
select distinct 
dish_name
from swiggy_data

select * from dim_dish


-----inseert data into tables 
---fact_swiggy_table 
INSERT INTO fact_swiggy_table (
    price_inr,
    date_id,
    rating,
    rating_count,
    location_id,     -- 5th column
    restaurant_id,   -- 6th column
    category_id,     -- 7th column
    dish_id          -- 8th column
)
SELECT 
    s.price_inr,  -- 1st
    dd.date_id,      -- 2nd
    s.rating,        -- 3rd
    s.rating_count,  -- 4th
    d1.location_id,  -- 5th
    dr.restaurant_id,-- 6th
    dc.category_id,  -- 7th
    dsh.dish_id      -- 8th
FROM Swiggy_Data s
JOIN dim_date dd ON dd.full_date = s.order_date
JOIN dim_location d1 ON d1.state = s.state AND d1.city = s.city AND d1.location = s.location
JOIN dim_restaurant dr ON dr.restaurant_name = s.restaurant_name
JOIN dim_category dc ON dc.category = s.category
JOIN dim_dish dsh ON dsh.dish_name = s.dish_name;

select * from fact_swiggy_table

```

### merge data 

---merge data 

```sql
select * from fact_swiggy_table f
join dim_date d on f.date_id=d.date_id
join dim_location l on f.location_id=l.location_id
join dim_category c on f.category_id=c.category_id
join dim_restaurant r on f.restaurant_id=r.restaurant_id
join dim_dish dsh on f.dish_id=dsh.dish_id
```


### KPI Development
Once the schema is built, compute core performance indicators:

***Basic KPIs***

Total Orders

Total Revenue (INR Million)

Average Dish Price

Average Rating


### Deep-Dive Business Analysis

***Date-Based Analysis***

Monthly order trends

Quarterly order trends

Year-wise growth

Day-of-week patterns


***Location-Based Analysis***

Top 10 cities by order volume

Revenue contribution by states


***Food Performance***

Top 10 restaurants by orders

Top categories (Indian, Chinese, etc.)

Most ordered dishes

Cuisine performance → Orders + Avg Rating


***Customer Spending Insights***

Buckets of customer spend:

Under 100

100–199

200–299

300–499

500+

With total order distribution across these ranges.


***Ratings Analysis***

Distribution of dish ratings from 1–5.



