select * from swiggy_data


--data cleaning and validation
-- null check 
---check for null values in each columns
select 
sum(case when State is null then 1 else 0 end ) as null_state,
sum(case when City is null then 1 else 0 end ) as null_city,
sum(case when order_date is null then 1 else 0 end ) as null_order_date,
sum(case when restaurant_name is null then 1 else 0 end ) as null_restaurant_name,
sum(case when location is null then 1 else 0 end ) as null_location ,
sum(case when category is null then 1 else 0 end ) as null_category,
sum(case when dish_name is null then 1 else 0 end ) as null_dish_name, 
sum(case when price_inr is null then 1 else 0 end ) as null_priceinr,
sum(case when rating is null then 1 else 0 end )as null_price,
sum(case when rating_count is null then 1 else 0 end ) as null_rating_count
from swiggy_data


--blank or empty strings 
select * from swiggy_data 
where  
State=' ' or City=' ' or order_date=' ' or  restaurant_name=' ' or location = ' ' 


--dupliactes detection
select 
state,city,order_date,restaurant_name,location,category,dish_name,price_inr,rating,rating_count,count(*) as cnt
from swiggy_data
group by state,city,order_date,restaurant_name,location,category,dish_name,price_inr,rating,rating_count
having count(*)>1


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


---merge data 

select * from fact_swiggy_table f
join dim_date d on f.date_id=d.date_id
join dim_location l on f.location_id=l.location_id
join dim_category c on f.category_id=c.category_id
join dim_restaurant r on f.restaurant_id=r.restaurant_id
join dim_dish dsh on f.dish_id=dsh.dish_id


-----Basic KPIs---------
----KPI Development
--Total Orders
select count(*) as total_orders
from fact_swiggy_table

--Total Revenue (INR Million)
select 
format(sum(convert(float,price_inr))/1000000,'n2') +' INR Million'
as total_revenue
from fact_swiggy_table

--Average Dish Price
select format(avg(convert(float,price_inr)),'N2') + ' INR million'
as avg_price_dish
from fact_swiggy_table

--Average Rating
select format(avg(convert(float,rating)),'N2') as avg_rating from fact_swiggy_table


select * from fact_swiggy_table
select * from dim_date

----Date-Based Analysis--------
--Monthly order trends
select 
d.month,
d.year ,
d.month_name ,
sum(price_inr) as total_revenue
from fact_swiggy_table f 
join dim_date d on f.date_id=d.date_id
group by d.month,
d.year ,
d.month_name 
order by sum(price_inr) desc

---Quarterly order trends
select d.year,d.quarter,count(*) as total_revenue
from fact_swiggy_table f 
join dim_date d on f.date_id=d.date_id
group by d.year,d.quarter

---Year-wise growth
select d.year, count(*) as total_orders from fact_swiggy_table f 
join dim_date d on f.date_id=d.date_id
group by d.year


--order by Day-of-week patterns
select 
datename (WEEKDAY ,d.full_date) as day_name,
count(*) as total_order 
from fact_swiggy_table f 
join dim_date d on d.date_id=f.date_id
group by datename (WEEKDAY ,d.full_date) , DATEPART(WEEKDAY ,d.full_date)
order by DATEPART(WEEKDAY ,d.full_date)


---Location-Based Analysis---
--Top 10 cities by order volume
select top 10 
l.city ,sum(f.price_inr) as total_revenue
from fact_swiggy_table f 
join dim_location l on l.location_id=f.location_id
group by l.city
order by sum(f.price_inr) desc  

--Revenue contribution by states
select l.state , sum(f.price_inr) as total_revenue from fact_swiggy_table f
join dim_location l on l.location_id=f.location_id
group by l.state
order by  sum(f.price_inr) desc 


----Food Performance---
----Top 10 restaurants by orders
select top 10  r.restaurant_name , sum(f.price_inr) as total_revenue
from fact_swiggy_table f 
join dim_restaurant r on r.restaurant_id = f.restaurant_id 
group by r.restaurant_name
order by sum(f.price_inr) desc 


---Top categories (Indian, Chinese, etc.)
select top 10 c.category , count(*) as total_order from fact_swiggy_table f join 
 dim_category c on c.category_id=f.category_id
group by c.category 
order by count(*)  desc 


---Most ordered dishes
select top 10
d.dish_name , count(*)  as total_order from fact_swiggy_table f 
join dim_dish d  on d.dish_id=f.dish_id
group by d.dish_name 
order by count(*) desc 


----Cuisine performance → Orders + Avg Rating
select c.category ,count(*) as total_order , avg(f.rating)as avg_rating from fact_swiggy_table f
join dim_category c on c.category_id = f.category_id
group by c.category 
order by total_order desc 


-----Customer Spending Insights---
--Buckets of customer spend:
--Under 100
--100–199
--200–299
--300–499
--500+
--With total order distribution across these ranges.

select 
case 
when convert ( float , price_inr) <100 then 'under 100'
when convert ( float , price_inr) between 100 and 199 then '100-199'
when convert (float , price_inr) between 200 and 299 then '200-299'
when convert (float, price_inr) between 300 and 499 then '300-499'
else '500+'
end as price_range,
count(*) as total_order
from fact_swiggy_table
group by 
case 
when convert ( float , price_inr) <100 then 'under 100'
when convert ( float , price_inr) between 100 and 199 then '100-199'
when convert (float , price_inr) between 200 and 299 then '200-299'
when convert (float, price_inr) between 300 and 499 then '300-499'
else '500+'
end 
order by total_order desc 


----Ratings Analysis
---Distribution of dish ratings from 1–5.
select  count(*) as rating_count  , rating from fact_swiggy_table f 
join dim_dish d on d.dish_id=f.dish_id 
group by rating
order by rating desc 






