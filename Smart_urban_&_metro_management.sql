CREATE TABLE passengers (
passenger_id SERIAL PRIMARY KEY,
full_name varchar(100) NOT NULL,
email varchar(150) UNIQUE NOT NULL,
phone VARCHAR(15) UNIQUE,
date_of_birth DATE NOT NULL,
gender VARCHAR(10) CHECK(gender in ('Male','female','Other')),
created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE smart_cards (
card_id SERIAL PRIMARY KEY,
passenger_id INT NOT NULL REFERENCES passengers(passenger_id),
card_number VARCHAR(20) UNIQUE NOT NULL,
balance NUMERIC(10,2) DEFAULT 0 CHECK (balance>=0),
issued_date DATE DEFAULT CURRENT_DATE,
expiry_date DATE NOT NULL,
status varchar(10) default 'active' check(status in ('active','blocked','expired'))
);

CREATE TABLE stations (
station_id SERIAL PRIMARY KEY,
station_name VARCHAR(100) NOT NULL,
station_code VARCHAR(10) UNIQUE NOT NULL,
city VARCHAR(50) NOT NULL,
zone VARCHAR(5),
capacity INT CHECK (capacity > 0)
);
drop table stations CASCADE;
CREATE TABLE routes (
route_id SERIAL PRIMARY KEY,
route_name VARCHAR(100) NOT NULL,
start_station INT REFERENCES stations(station_id),
end_station INT REFERENCES stations(station_id),
distance_km NUMERIC(6,2) CHECK (distance_km > 0),
base_fare NUMERIC(6,2) CHECK (base_fare >= 0)
);

CREATE TABLE trains (
train_id SERIAL PRIMARY KEY,
train_number VARCHAR(20) UNIQUE NOT NULL,
route_id INT REFERENCES routes(route_id),
capacity INT NOT NULL CHECK (capacity > 0 AND capacity <= 2000),
status VARCHAR(20) DEFAULT 'operational'
CHECK (status IN ('operational','maintenance','retired'))
);

CREATE TABLE bookings (
booking_id SERIAL PRIMARY KEY,
passenger_id INT REFERENCES passengers(passenger_id),
train_id INT REFERENCES trains(train_id),
from_station INT REFERENCES stations(station_id),
to_station INT REFERENCES stations(station_id),
booking_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
travel_date DATE NOT NULL,
fare NUMERIC(8,2) NOT NULL,
status VARCHAR(15) DEFAULT 'confirmed' CHECK (status IN ('confirmed','cancelled','completed'))
);
drop table bookings CASCADE;
CREATE TABLE maintenance_logs (
log_id SERIAL PRIMARY KEY,
train_id INT REFERENCES trains(train_id),
station_id INT REFERENCES stations(station_id),
scheduled_date DATE NOT NULL,
completed_date DATE,
technician VARCHAR(100),
status VARCHAR(15) DEFAULT 'pending' CHECK (status IN ('pending','in_progress','completed'))
);

CREATE TABLE payments (
payment_id SERIAL PRIMARY KEY,
booking_id INT REFERENCES bookings(booking_id),
card_id INT REFERENCES smart_cards(card_id),
amount NUMERIC(10,2) NOT NULL,
payment_mode VARCHAR(20) CHECK (payment_mode IN ('smart_card','cash','upi','card')),
payment_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
status VARCHAR(15) DEFAULT 'success'
CHECK (status IN ('success','failed','refunded'))
);

CREATE TABLE complaints (
complaint_id SERIAL PRIMARY KEY,
passenger_id INT REFERENCES passengers(passenger_id),
booking_id INT REFERENCES bookings(booking_id),
category VARCHAR(50),
filed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
resolved_at TIMESTAMP,
status VARCHAR(15) DEFAULT 'open'
CHECK (status IN ('open','in_progress','resolved','closed'))
);

INSERT INTO passengers(full_name,email,phone,date_of_birth,gender)
VALUES
('Vaibhav Rajput','vaibhav@gmail.com','984552585','2001-05-10','Male'),
('Piyush Yadav','piyush@gmail.com','9876543211','2000-08-15','female'),
('Aman Singh','aman@gmail.com','9474595258','1999-12-20','Male');


INSERT INTO smart_cards(
passenger_id, card_number, balance, expiry_date,status)VALUES
(1,'XXXXX1001',5000,'2030-12-31','active'),
(2,'XXXXX1002',4500,'2031-05-12','active'),
(1,'XXXXX1003',6000,'2034-06-03','active');

INSERT INTO stations (station_name, station_code, city, zone, capacity)
values('Rajiv  Chowk','DL05','Delhi','A', 50000),
('Char Bagh','DL10','Delhi','B', 45000),
('Kashmere Gate','DL08','Delhi','C', 30000),
('Haus Khas','DL09','Delhi','D', 35000);

INSERT INTO routes (route_name,start_station,end_station,distance_km,base_fare)
VALUES('Blue Line',1,2,22.50,40),
('Yellow Line',4,1,15.00,30);

INSERT INTO trains
(train_number,route_id,capacity,status)
VALUES('DL1001',1,1200,'operational'),
('DL1002',2,1500,'operational');

INSERT INTO bookings
(passenger_id,train_id,from_station,to_station,travel_date,fare,status)
VALUES(1,1,1,2,'2026-05-20',50,'confirmed'),
(2,1,1,2,'2026-05-20',50,'confirmed'),
(3,2,4,1,'2026-05-21',40,'confirmed');

INSERT INTO payments
(booking_id,card_id,amount,payment_mode,status)
VALUES(1,1,50,'smart_card','success'),
(2,2,50,'upi','success'),
(3,3,40,'cash','success');


INSERT INTO maintenance_logs
(train_id,station_id,scheduled_date,technician,status)
VALUES(1,1,'2026-05-15','Mahesh','pending'),
(2,4,'2026-05-16','Mamta','in_progress');

INSERT INTO complaints
(passenger_id,booking_id,category,description,status)
VALUES(1,1,'Delay','Train arrived late','open'),
(2,2,'Cleanliness','Station was dirty','in_progress');

-- ACID TRANSACTION
BEGIN;
INSERT INTO bookings
(passenger_id,train_id,from_station,to_station,travel_date,fare,status)
VALUES
(1,1,1,2,'2026-06-01',60,'confirmed');
INSERT INTO payments
(booking_id,card_id,amount,payment_mode,status)
VALUES
(currval('bookings_booking_id_seq'),1,60,'smart_card','success');
COMMIT;

ROLLBACK;

-- INNER JOIN
SELECT
p.full_name, t.train_number, s1.station_name AS from_station,
s2.station_name AS to_station, b.travel_date, b.fare
FROM bookings b
INNER JOIN passengers p
ON p.passenger_id = p.passenger_id

INNER JOIN trains t
ON b.train_id = t.train_id

INNER JOIN stations s1
ON b.from_station = s1.station_id

INNER JOIN stations s2
ON b.to_station = s2.station_id;

-- LEFT JOIN
SELECT 
p.full_name,
c.category,
c.status
FROM passengers p
LEFT JOIN complaints c
ON p.passenger_id = c.passenger_id;

-- SELF JOIN 
SELECT 
s1.station_name AS station_1,
s2.station_name AS station_2,
s1.city
FROM stations s1
JOIN stations s2
ON s1.city = s2.city
AND s1.station_id < s2.station_id;

-- CROSS JOIN
SELECT 
t.train_number,
s.station_name
FROM trains t
CROSS JOIN stations s;

--STORED PROCEDURE
CREATE OR REPLACE PROCEDURE recharge_card(
p_card_number VARCHAR,
p_amount NUMERIC
)
LANGUAGE plpgsql
AS
$$
BEGIN

UPDATE smart_cards
SET balance = balance + p_amount
WHERE card_number = p_card_number;

END;
$$;

CALL recharge_card('XXXXX1001',500);

-- TRIGGER
CREATE OR REPLACE FUNCTION deduct_balance()
RETURNS TRIGGER AS
$$
BEGIN
IF NEW.payment_mode = 'smart_card' THEN
UPDATE smart_cards
SET balance = balance - NEW.amount
WHERE card_id = NEW.card_id;
END IF;
RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_deduct_balance
AFTER INSERT ON payments
FOR EACH ROW
EXECUTE FUNCTION deduct_balance();

-- VIEW
CREATE VIEW daily_revenue AS
SELECT 
DATE(payment_time) AS payment_day,
SUM(amount) AS total_revenue
FROM payments
GROUP BY DATE(payment_time);

SELECT * FROM daily_revenue;

-- INDEXING
CREATE INDEX idx_passenger
ON passengers(email);

CREATE INDEX idx_booking_travel
ON bookings(travel_date);

-- ADVANCED SQL
SELECT 
EXTRACT(MONTH FROM payment_time) AS month,
SUM(amount) AS total_revenue,
AVG(amount) AS average_payment,
COUNT(*) AS total_transactions
FROM payments
GROUP BY month
ORDER BY month;

SELECT 
s.station_name,
COUNT(b.booking_id) AS total_bookings,
RANK() OVER(
ORDER BY COUNT(b.booking_id) DESC
) AS station_rank
FROM stations s
JOIN bookings b
ON s.station_id = b.from_station
GROUP BY s.station_name;

SELECT amount::INTEGER
FROM payments;

SELECT 
DATE(booking_date) AS booking_day,
COUNT(*) AS total_bookings
FROM bookings
GROUP BY booking_day
ORDER BY booking_day;


-- EXPORT MONTHLY REPORT CSV
COPY(
SELECT 
DATE(payment_time) AS payment_day,
SUM(amount) AS total_revenue
FROM payments
GROUP BY DATE(payment_time)
ORDER BY payment_day
)
TO 'E:\Vaibhav_Play\practice\Smart_Urban&Metro\revenue.csv'
DELIMITER ','
CSV HEADER;