-- Restaurant Management Database: schema, sample data, indexes, and views
-- Tested target syntax: MySQL 8.0.16+ (CHECK constraints require 8.0.16+).
-- Non-destructive setup: no database or table is dropped.
-- Run once against a NEW/EMPTY RestaurantDB schema; pre-existing tables will cause an error.
-- The inserted records are fictional demonstration data.

CREATE DATABASE IF NOT EXISTS RestaurantDB
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE RestaurantDB; 

-- Set safe SQL mode for MySQL 8 (optional)
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION,ONLY_FULL_GROUP_BY';

-- ======================================================================
-- PART 1: SCHEMA (tables, keys, constraints) - English names
-- ======================================================================

-- Person (supertype)
CREATE TABLE Person (
    Person_ID INT PRIMARY KEY AUTO_INCREMENT,
    FirstName VARCHAR(45) NOT NULL,
    LastName VARCHAR(45) NOT NULL,
    Phone VARCHAR(20),
    Email VARCHAR(100),
    PersonType VARCHAR(20) NOT NULL, -- 'Staff' or 'Customer'
    CONSTRAINT chk_person_type CHECK (PersonType IN ('Staff', 'Customer'))
) ENGINE=InnoDB;

-- Staff (subtype of Person)
CREATE TABLE Staff (
    Person_ID INT PRIMARY KEY,
    EmploymentDate DATE NOT NULL,
    Role VARCHAR(20) NOT NULL, -- Manager, Chef, Waiter, DeliveryStaff, InventoryClerk
    CONSTRAINT chk_staff_role CHECK (Role IN ('Manager', 'Chef', 'Waiter', 'DeliveryStaff', 'InventoryClerk')),
    FOREIGN KEY (Person_ID) REFERENCES Person(Person_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Staff subtypes
CREATE TABLE Manager (
    Person_ID INT PRIMARY KEY,
    FOREIGN KEY (Person_ID) REFERENCES Staff(Person_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Chef (
    Person_ID INT PRIMARY KEY,
    Specialty VARCHAR(50),
    FOREIGN KEY (Person_ID) REFERENCES Staff(Person_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Waiter (
    Person_ID INT PRIMARY KEY,
    Section VARCHAR(20),
    FOREIGN KEY (Person_ID) REFERENCES Staff(Person_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE DeliveryStaff (
    Person_ID INT PRIMARY KEY,
    VehicleType VARCHAR(20),
    FOREIGN KEY (Person_ID) REFERENCES Staff(Person_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE InventoryClerk (
    Person_ID INT PRIMARY KEY,
    FOREIGN KEY (Person_ID) REFERENCES Staff(Person_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Customer (subtype of Person)
CREATE TABLE Customer (
    Person_ID INT PRIMARY KEY,
    LoyaltyPoints INT NOT NULL DEFAULT 0,
    PreferredPaymentMethod VARCHAR(20),
    DeliveryAddress VARCHAR(200),
    FOREIGN KEY (Person_ID) REFERENCES Person(Person_ID) ON DELETE CASCADE,
    CONSTRAINT chk_loyalty_nonnegative CHECK (LoyaltyPoints >= 0)
) ENGINE=InnoDB;

-- Menu_Item
CREATE TABLE Menu_Item (
    Item_ID INT PRIMARY KEY AUTO_INCREMENT,
    Name VARCHAR(100) NOT NULL,
    Description TEXT,
    Price DECIMAL(10,2) NOT NULL,
    Category VARCHAR(50) NOT NULL,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_menu_price_positive CHECK (Price > 0)
) ENGINE=InnoDB;

-- Supplier
CREATE TABLE Supplier (
    Supplier_ID INT PRIMARY KEY AUTO_INCREMENT,
    Name VARCHAR(100) NOT NULL,
    ContactPerson VARCHAR(100),
    Phone VARCHAR(20) NOT NULL
) ENGINE=InnoDB;

-- Ingredient
CREATE TABLE Ingredient (
    Ingredient_ID INT PRIMARY KEY AUTO_INCREMENT,
    Name VARCHAR(100) NOT NULL,
    Unit VARCHAR(20) NOT NULL,
    CurrentStock DECIMAL(10,3) NOT NULL,
    ReorderLevel DECIMAL(10,3) NOT NULL,
    Supplier_ID INT NOT NULL,
    FOREIGN KEY (Supplier_ID) REFERENCES Supplier(Supplier_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_ingredient_stock CHECK (CurrentStock >= 0),
    CONSTRAINT chk_ingredient_reorder CHECK (ReorderLevel >= 0)
) ENGINE=InnoDB;

-- Restaurant Table
CREATE TABLE Restaurant_Table (
    Table_ID INT PRIMARY KEY AUTO_INCREMENT,
    TableNumber VARCHAR(10) NOT NULL UNIQUE,
    Capacity INT NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Vacant', -- Vacant, Occupied, Reserved, Cleaning
    CONSTRAINT chk_table_capacity CHECK (Capacity BETWEEN 1 AND 12),
    CONSTRAINT chk_table_status CHECK (Status IN ('Vacant', 'Occupied', 'Reserved', 'Cleaning'))
) ENGINE=InnoDB;

-- Orders (master order table)
-- includes timestamps
CREATE TABLE Orders (
    Order_ID INT PRIMARY KEY AUTO_INCREMENT,
    OrderDateTime DATETIME NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Received', -- Received, Preparing, Ready, Paid, Cancelled
    Type VARCHAR(10) NOT NULL, -- Dine-in, Online, Takeaway
    SpecialInstructions TEXT,
    Customer_ID INT NOT NULL,
    Waiter_ID INT,
    Chef_ID INT,
    Table_ID INT,
    time_received TIMESTAMP NULL,
    time_kitchen_start TIMESTAMP NULL,
    time_ready TIMESTAMP NULL,
    time_delivered TIMESTAMP NULL,
    FOREIGN KEY (Customer_ID) REFERENCES Customer(Person_ID) ON DELETE RESTRICT,
    FOREIGN KEY (Table_ID) REFERENCES Restaurant_Table(Table_ID) ON DELETE SET NULL,
    FOREIGN KEY (Chef_ID) REFERENCES Chef(Person_ID) ON DELETE SET NULL,
    FOREIGN KEY (Waiter_ID) REFERENCES Waiter(Person_ID) ON DELETE SET NULL,
    CONSTRAINT chk_order_status CHECK (Status IN ('Received', 'Preparing', 'Ready', 'Served', 'Paid', 'Cancelled')),
    CONSTRAINT chk_order_type CHECK (Type IN ('Dine-in', 'Online', 'Takeaway'))
) ENGINE=InnoDB;

-- Order_Line (weak entity)
CREATE TABLE Order_Line (
    Order_ID INT NOT NULL,
    Item_ID INT NOT NULL,
    Quantity INT NOT NULL,
    SpecialRequest TEXT,
    LineSubtotal DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (Order_ID, Item_ID),
    FOREIGN KEY (Order_ID) REFERENCES Orders(Order_ID) ON DELETE CASCADE,
    FOREIGN KEY (Item_ID) REFERENCES Menu_Item(Item_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_order_line_qty CHECK (Quantity > 0),
    CONSTRAINT chk_order_line_subtotal CHECK (LineSubtotal >= 0)
) ENGINE=InnoDB;

-- Reservation
CREATE TABLE Reservation (
    Reservation_ID INT PRIMARY KEY AUTO_INCREMENT,
    ReservationDateTime DATETIME NOT NULL,
    PartySize INT NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Confirmed', -- Confirmed, Checked-in, Cancelled, No-show
    Customer_ID INT NOT NULL,
    Table_ID INT NOT NULL,
    FOREIGN KEY (Customer_ID) REFERENCES Customer(Person_ID) ON DELETE CASCADE,
    FOREIGN KEY (Table_ID) REFERENCES Restaurant_Table(Table_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_reservation_party CHECK (PartySize > 0),
    CONSTRAINT chk_reservation_status CHECK (Status IN ('Confirmed', 'Checked-in', 'Cancelled', 'No-show'))
) ENGINE=InnoDB;

-- Delivery
CREATE TABLE Delivery (
    Delivery_ID INT PRIMARY KEY AUTO_INCREMENT,
    Status VARCHAR(20) NOT NULL DEFAULT 'Assigned', -- Assigned, Picked Up, On the way, Delivered, Failed
    DeliveryAddress VARCHAR(200) NOT NULL,
    Order_ID INT NOT NULL UNIQUE,
    DeliveryStaff_ID INT NOT NULL,
    time_assigned TIMESTAMP NULL,
    time_picked_up TIMESTAMP NULL,
    time_delivered TIMESTAMP NULL,
    FOREIGN KEY (Order_ID) REFERENCES Orders(Order_ID) ON DELETE CASCADE,
    FOREIGN KEY (DeliveryStaff_ID) REFERENCES DeliveryStaff(Person_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_delivery_status CHECK (Status IN ('Assigned', 'Picked Up', 'On the way', 'Delivered', 'Failed'))
) ENGINE=InnoDB;

-- Purchase_Order
CREATE TABLE Purchase_Order (
    PO_ID INT PRIMARY KEY AUTO_INCREMENT,
    OrderDate DATE NOT NULL,
    ExpectedDeliveryDate DATE,
    Status VARCHAR(20) NOT NULL DEFAULT 'Pending', -- Pending, Ordered, Delivered, Cancelled
    Clerk_ID INT NOT NULL,
    Supplier_ID INT NOT NULL,
    FOREIGN KEY (Clerk_ID) REFERENCES InventoryClerk(Person_ID) ON DELETE RESTRICT,
    FOREIGN KEY (Supplier_ID) REFERENCES Supplier(Supplier_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_purchase_order_status CHECK (Status IN ('Pending', 'Ordered', 'Delivered', 'Cancelled'))
) ENGINE=InnoDB;

-- PO_Line (purchase order lines)
CREATE TABLE PO_Line (
    PO_ID INT NOT NULL,
    Ingredient_ID INT NOT NULL,
    Quantity_Ordered DECIMAL(10,3) NOT NULL,
    Unit_Cost DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (PO_ID, Ingredient_ID),
    FOREIGN KEY (PO_ID) REFERENCES Purchase_Order(PO_ID) ON DELETE CASCADE,
    FOREIGN KEY (Ingredient_ID) REFERENCES Ingredient(Ingredient_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_po_line_qty CHECK (Quantity_Ordered > 0),
    CONSTRAINT chk_po_line_cost CHECK (Unit_Cost >= 0)
) ENGINE=InnoDB;

-- Recipe_Line (recipe ingredients per menu item)
CREATE TABLE Recipe_Line (
    Item_ID INT NOT NULL,
    Ingredient_ID INT NOT NULL,
    Quantity_Required DECIMAL(10,3) NOT NULL,
    PRIMARY KEY (Item_ID, Ingredient_ID),
    FOREIGN KEY (Item_ID) REFERENCES Menu_Item(Item_ID) ON DELETE CASCADE,
    FOREIGN KEY (Ingredient_ID) REFERENCES Ingredient(Ingredient_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_recipe_quantity CHECK (Quantity_Required > 0)
) ENGINE=InnoDB;

-- ======================================================================
-- PART 2: SAMPLE DATA (adapted from your data, English names)
-- ======================================================================

-- Persons (customers & staff)
INSERT INTO Person (FirstName, LastName, Phone, Email, PersonType) VALUES
('Michael', 'Brown', '555-0101', 'michael.b@email.com', 'Customer'),
('Emily', 'Davis', '555-0102', 'emily.d@email.com', 'Customer'),
('James', 'Wilson', '555-0103', 'james.w@email.com', 'Customer'),
('Emma', 'Taylor', '555-0104', 'emma.t@email.com', 'Customer'),
('David', 'Miller', '555-0105', 'david.m@email.com', 'Staff'),
('Sarah', 'Anderson', '555-0106', 'sarah.a@email.com', 'Staff'),
('Robert', 'Thomas', '555-0107', 'robert.t@email.com', 'Staff'),
('Alex', 'Johnson', '555-0108', 'alex.j@email.com', 'Staff'),
('Lisa', 'Wang', '555-0109', 'lisa.w@email.com', 'Staff');

-- Customers
INSERT INTO Customer (Person_ID, LoyaltyPoints, PreferredPaymentMethod, DeliveryAddress) VALUES
(1, 150, 'Credit Card', '123 Main St, Apt 4B'),
(2, 75, 'Cash', '456 Oak Ave'),
(3, 200, 'Credit Card', '789 Pine Rd'),
(4, 50, 'Mobile Pay', '321 Elm St');

-- Staff and subtypes
INSERT INTO Staff (Person_ID, EmploymentDate, Role) VALUES
(5, '2023-01-15', 'Manager'),
(6, '2023-03-20', 'Chef'),
(7, '2023-05-10', 'Waiter'),
(8, '2023-07-15', 'DeliveryStaff'),
(9, '2023-09-01', 'InventoryClerk');

INSERT INTO Manager (Person_ID) VALUES (5);
INSERT INTO Chef (Person_ID, Specialty) VALUES (6, 'Italian Cuisine');
INSERT INTO Waiter (Person_ID, Section) VALUES (7, 'Main Hall');
INSERT INTO DeliveryStaff (Person_ID, VehicleType) VALUES (8, 'Motorcycle');
INSERT INTO InventoryClerk (Person_ID) VALUES (9);

-- Suppliers
INSERT INTO Supplier (Name, ContactPerson, Phone) VALUES
('Fresh Foods Inc.', 'John Smith', '555-0201'),
('Quality Meats Ltd.', 'Maria Garcia', '555-0202'),
('Dairy Distributors', 'Tom Wilson', '555-0203'),
('Beverage Supply Co.', 'Lisa Chen', '555-0204'),
('Spice World', 'Ahmed Hassan', '555-0205');

-- Menu Items
INSERT INTO Menu_Item (Name, Description, Price, Category, IsActive) VALUES
('Caesar Salad', 'Fresh romaine lettuce with Caesar dressing', 8.99, 'Starter', TRUE),
('Margherita Pizza', 'Classic pizza with tomato sauce and mozzarella', 12.99, 'Main', TRUE),
('Grilled Salmon', 'Atlantic salmon with lemon butter sauce', 18.99, 'Main', TRUE),
('Chocolate Cake', 'Rich chocolate cake with ganache', 6.99, 'Dessert', TRUE),
('Iced Tea', 'Freshly brewed iced tea', 2.99, 'Drink', TRUE),
('Garlic Bread', 'Toasted bread with garlic butter', 4.99, 'Starter', TRUE),
('Spaghetti Carbonara', 'Pasta with eggs, cheese, pancetta', 14.99, 'Main', TRUE),
('Tiramisu', 'Italian coffee-flavored dessert', 7.99, 'Dessert', TRUE),
('Mineral Water', 'Sparkling or still', 1.99, 'Drink', TRUE),
('Seasonal Soup', 'Chef''s special soup of the day', 5.99, 'Starter', TRUE);

-- Ingredients
INSERT INTO Ingredient (Name, Unit, CurrentStock, ReorderLevel, Supplier_ID) VALUES
('Lettuce', 'kg', 15.5, 5.0, 1),
('Tomatoes', 'kg', 20.0, 8.0, 1),
('Salmon', 'kg', 12.0, 4.0, 2),
('Chicken Breast', 'kg', 18.5, 6.0, 2),
('Mozzarella Cheese', 'kg', 8.0, 3.0, 3),
('Flour', 'kg', 25.0, 10.0, 1),
('Sugar', 'kg', 15.0, 5.0, 1),
('Coffee Beans', 'kg', 6.5, 2.0, 4),
('Tea Leaves', 'kg', 4.0, 1.5, 4),
('Garlic', 'kg', 3.5, 1.0, 5),
('Olive Oil', 'liter', 12.0, 5.0, 5),
('Eggs', 'piece', 120, 50, 3);

-- Recipe lines
INSERT INTO Recipe_Line (Item_ID, Ingredient_ID, Quantity_Required) VALUES
(1, 1, 0.2), -- Caesar Salad -> Lettuce
(1, 2, 0.1), -- Caesar Salad -> Tomatoes
(2, 2, 0.3), -- Margherita -> Tomatoes
(2, 5, 0.15), -- Margherita -> Cheese
(2, 6, 0.25), -- Margherita -> Flour
(3, 3, 0.25), -- Grilled Salmon -> Salmon
(4, 7, 0.1), -- Chocolate Cake -> Sugar
(4, 6, 0.15), -- Chocolate Cake -> Flour
(6, 10, 0.05),-- Garlic Bread -> Garlic
(6, 6, 0.1), -- Garlic Bread -> Flour
(7, 12, 2), -- Carbonara -> Eggs
(7, 5, 0.1); -- Carbonara -> Cheese

-- Restaurant tables
INSERT INTO Restaurant_Table (TableNumber, Capacity, Status) VALUES
('T01', 2, 'Vacant'),
('T02', 4, 'Vacant'),
('T03', 6, 'Vacant'),
('T04', 2, 'Vacant'),
('T05', 4, 'Vacant'),
('T06', 8, 'Vacant'),
('T07', 4, 'Vacant'),
('T08', 2, 'Vacant');

-- Orders with timestamps
INSERT INTO Orders (OrderDateTime, Status, Type, SpecialInstructions, Customer_ID, Waiter_ID, Chef_ID, Table_ID, time_received, time_kitchen_start, time_ready) VALUES
('2024-01-15 12:30:00', 'Paid', 'Dine-in', 'No onions', 1, 7, 6, 1, '2024-01-15 12:30:00', '2024-01-15 12:32:00', '2024-01-15 12:45:00'),
('2024-01-15 13:15:00', 'Paid', 'Online', 'Extra napkins', 2, NULL, 6, NULL, '2024-01-15 13:15:00', '2024-01-15 13:17:00', '2024-01-15 13:30:00'),
('2024-01-14 19:30:00', 'Paid', 'Takeaway', 'Allergic to peanuts', 3, 7, 6, NULL, '2024-01-14 19:30:00', '2024-01-14 19:32:00', '2024-01-14 19:45:00'),
('2024-01-13 11:45:00', 'Paid', 'Dine-in', 'Birthday celebration', 4, 7, 6, 2, '2024-01-13 11:45:00', '2024-01-13 11:47:00', '2024-01-13 12:00:00'),
('2024-01-12 18:00:00', 'Ready', 'Dine-in', 'Table by window', 1, 7, 6, 3, '2024-01-12 18:00:00', '2024-01-12 18:02:00', '2024-01-12 18:20:00'),
('2024-01-12 20:15:00', 'Preparing', 'Online', 'Contactless delivery', 2, NULL, 6, NULL, '2024-01-12 20:15:00', '2024-01-12 20:17:00', NULL),
('2024-01-11 14:30:00', 'Received', 'Takeaway', 'Separate sauces', 3, NULL, 6, NULL, '2024-01-11 14:30:00', NULL, NULL);

-- Order lines
INSERT INTO Order_Line (Order_ID, Item_ID, Quantity, SpecialRequest, LineSubtotal) VALUES
(1, 1, 1, 'Dressing on side', 8.99),
(1, 2, 1, 'Extra cheese', 12.99),
(2, 3, 1, 'Well done', 18.99),
(2, 5, 2, 'No sugar', 5.98),
(3, 2, 2, 'Half pepperoni', 25.98),
(3, 4, 1, 'Add ice cream', 6.99),
(4, 1, 1, NULL, 8.99),
(4, 3, 1, 'Medium rare', 18.99),
(5, 6, 2, 'Extra garlic', 9.98),
(5, 7, 1, NULL, 14.99),
(6, 8, 1, 'Decaf option', 7.99),
(6, 9, 3, NULL, 5.97),
(7, 10, 1, 'Extra bread', 5.99),
(7, 2, 1, NULL, 12.99);

-- Reservations
INSERT INTO Reservation (ReservationDateTime, PartySize, Status, Customer_ID, Table_ID) VALUES
('2024-01-16 19:00:00', 4, 'Confirmed', 1, 2),
('2024-01-16 20:30:00', 2, 'Confirmed', 2, 1),
('2024-01-17 12:30:00', 6, 'Confirmed', 3, 3),
('2024-01-18 18:00:00', 8, 'Confirmed', 4, 6);

-- Purchase orders
INSERT INTO Purchase_Order (OrderDate, ExpectedDeliveryDate, Status, Clerk_ID, Supplier_ID) VALUES
('2024-01-10', '2024-01-15', 'Delivered', 9, 1),
('2024-01-12', '2024-01-17', 'Ordered', 9, 2),
('2024-01-15', '2024-01-20', 'Pending', 9, 3);

-- PO lines
INSERT INTO PO_Line (PO_ID, Ingredient_ID, Quantity_Ordered, Unit_Cost) VALUES
(1, 1, 10.0, 2.50),
(1, 2, 15.0, 1.80),
(2, 3, 8.0, 12.00),
(2, 4, 12.0, 8.50),
(3, 5, 5.0, 9.00);

-- Delivery records
INSERT INTO Delivery (Status, DeliveryAddress, Order_ID, DeliveryStaff_ID, time_assigned, time_picked_up, time_delivered) VALUES
('Delivered', '456 Oak Ave', 2, 8, '2024-01-15 13:20:00', '2024-01-15 13:35:00', '2024-01-15 13:55:00'),
('On the way', '123 Main St, Apt 4B', 6, 8, '2024-01-12 20:20:00', '2024-01-12 20:30:00', NULL),
('Assigned', '789 Pine Rd', 7, 8, '2024-01-11 14:35:00', NULL, NULL);

-- ======================================================================
-- PART 3: INDEXES FOR COMMON QUERY PATTERNS
-- ======================================================================

CREATE INDEX idx_Person_Name ON Person(LastName, FirstName);
CREATE UNIQUE INDEX idx_Person_Email ON Person(Email);
CREATE INDEX idx_Order_DateTime ON Orders(OrderDateTime);
CREATE INDEX idx_Order_Status ON Orders(Status);
CREATE INDEX idx_Order_Customer ON Orders(Customer_ID);
CREATE INDEX idx_MenuItem_Category ON Menu_Item(Category);
CREATE INDEX idx_MenuItem_Price ON Menu_Item(Price);
CREATE INDEX idx_Reservation_DateTime ON Reservation(ReservationDateTime);
CREATE INDEX idx_Reservation_Table ON Reservation(Table_ID);
CREATE INDEX idx_Delivery_Status ON Delivery(Status);
CREATE INDEX idx_Delivery_Staff ON Delivery(DeliveryStaff_ID);
CREATE INDEX idx_OrderLine_Item ON Order_Line(Item_ID);
CREATE INDEX idx_Ingredient_Stock ON Ingredient(CurrentStock);
CREATE INDEX idx_Order_Complete ON Orders(Customer_ID, Status, OrderDateTime);


-- ======================================================================
-- PART 4: READ-ONLY BUSINESS VIEWS (not a user authorization system)
-- ======================================================================

-- Only Paid orders count as recognized sample revenue.
CREATE OR REPLACE VIEW v_daily_revenue AS
SELECT DATE(o.OrderDateTime) AS sales_date,
       COUNT(DISTINCT o.Order_ID) AS paid_orders,
       COALESCE(SUM(ol.LineSubtotal), 0) AS revenue
FROM Orders o
JOIN Order_Line ol ON ol.Order_ID = o.Order_ID
WHERE o.Status = 'Paid'
GROUP BY DATE(o.OrderDateTime);

CREATE OR REPLACE VIEW v_kitchen_order_queue AS
SELECT o.Order_ID, o.OrderDateTime, o.Status, o.Type,
       rt.TableNumber,
       mi.Name AS menu_item, ol.Quantity, ol.SpecialRequest
FROM Orders o
JOIN Order_Line ol ON ol.Order_ID = o.Order_ID
JOIN Menu_Item mi ON mi.Item_ID = ol.Item_ID
LEFT JOIN Restaurant_Table rt ON rt.Table_ID = o.Table_ID
WHERE o.Status IN ('Received', 'Preparing');

-- Demonstrates reporting across customers and orders; it is NOT scoped to a login.
CREATE OR REPLACE VIEW v_customer_order_history AS
SELECT c.Person_ID AS Customer_ID,
       CONCAT(p.FirstName, ' ', p.LastName) AS customer_name,
       o.Order_ID, o.OrderDateTime, o.Status, o.Type,
       COALESCE(SUM(ol.LineSubtotal), 0) AS order_total
FROM Customer c
JOIN Person p ON p.Person_ID = c.Person_ID
JOIN Orders o ON o.Customer_ID = c.Person_ID
LEFT JOIN Order_Line ol ON ol.Order_ID = o.Order_ID
GROUP BY c.Person_ID, p.FirstName, p.LastName,
         o.Order_ID, o.OrderDateTime, o.Status, o.Type;

CREATE OR REPLACE VIEW v_low_stock_alert AS
SELECT i.Ingredient_ID, i.Name AS ingredient,
       i.Unit, i.CurrentStock, i.ReorderLevel,
       s.Name AS supplier,
       GREATEST(i.ReorderLevel - i.CurrentStock, 0) AS min_replenishment_quantity
FROM Ingredient i
JOIN Supplier s ON s.Supplier_ID = i.Supplier_ID
WHERE i.CurrentStock <= i.ReorderLevel;
