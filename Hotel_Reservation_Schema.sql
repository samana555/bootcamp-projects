-- Drop tables if they exist (order matters due to FK constraints)
DROP TABLE IF EXISTS Payments, Bookings, SpecialRates, PeakSeasons, Rooms, Guests;

-- Guests table
CREATE TABLE Guests (
    GuestID SERIAL PRIMARY KEY,
    FirstName VARCHAR(50),
    LastName VARCHAR(50),
    Email VARCHAR(100),
    PhoneNumber VARCHAR(20)
);

-- Rooms table
CREATE TABLE Rooms (
    RoomID SERIAL PRIMARY KEY,
    RoomNumber VARCHAR(10) UNIQUE,
    Type VARCHAR(50),
    PricePerNight DECIMAL(10,2),
    AvailabilityStatus BOOLEAN DEFAULT TRUE
);

-- Bookings table
CREATE TABLE Bookings (
    BookingID SERIAL PRIMARY KEY,
    GuestID INT REFERENCES Guests(GuestID),
    RoomID INT REFERENCES Rooms(RoomID),
    CheckInDate DATE,
    CheckOutDate DATE,
    TotalCost DECIMAL(10,2)
);

-- Payments table
CREATE TABLE Payments (
    PaymentID SERIAL PRIMARY KEY,
    BookingID INT REFERENCES Bookings(BookingID),
    PaymentDate DATE,
    Amount DECIMAL(10,2),
    PaymentMethod VARCHAR(50)
);

-- Special Rates table
CREATE TABLE SpecialRates (
    RateID SERIAL PRIMARY KEY,
    RoomID INT REFERENCES Rooms(RoomID),
    StartDate DATE,
    EndDate DATE,
    SpecialPrice DECIMAL(10,2)
);

-- Peak Seasons table
CREATE TABLE PeakSeasons (
    RateID SERIAL PRIMARY KEY,
    RoomID INT REFERENCES Rooms(RoomID),
    StartDate DATE,
    EndDate DATE,
    SpecialPrice DECIMAL(10,2)
);

-- Sample Data
INSERT INTO Guests (FirstName, LastName, Email, PhoneNumber)
VALUES 
('Eliz', 'Martin', 'eliz@example.com', '123-456-7890'),
('James', 'Smith', 'james@example.com', '123-456-7890'),
('Mary', 'Johnson', 'mary@example.com', '123-456-7890'),
('Michael', 'Davis', 'michael@example.com', '123-456-7890');

INSERT INTO Rooms (RoomNumber, Type, PricePerNight)
VALUES 
('101', 'Single', 100.00),
('102', 'Double', 150.00),
('201', 'Suite', 250.00);

-- Stored Procedure: Book a room
CREATE OR REPLACE FUNCTION CreateBooking(p_guest_id INT, p_room_id INT, p_checkin DATE, p_checkout DATE)
RETURNS VOID AS $$
DECLARE
    room_available BOOLEAN;
    days INT;
    base_price DECIMAL(10,2);
    total_price DECIMAL(10,2);
BEGIN
    SELECT AvailabilityStatus INTO room_available FROM Rooms WHERE RoomID = p_room_id;
    IF NOT room_available THEN
        RAISE EXCEPTION 'Room not available';
    END IF;

    SELECT pricepernight INTO base_price FROM Rooms WHERE RoomID = p_room_id;
    SELECT (p_checkout - p_checkin) INTO days;
    total_price := days * base_price;

    INSERT INTO Bookings (GuestID, RoomID, CheckInDate, CheckOutDate, TotalCost)
    VALUES (p_guest_id, p_room_id, p_checkin, p_checkout, total_price);

    UPDATE Rooms SET AvailabilityStatus = FALSE WHERE RoomID = p_room_id;
END;
$$ LANGUAGE plpgsql;

-- Trigger: Set room as available after checkout
CREATE OR REPLACE FUNCTION UpdateRoomAvailability()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE Rooms SET AvailabilityStatus = TRUE
    WHERE RoomID = OLD.RoomID;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_UpdateAvailability
AFTER DELETE ON Bookings
FOR EACH ROW
EXECUTE FUNCTION UpdateRoomAvailability();

-- Complex Query: Frequent Guests
SELECT 
    g.GuestID,
    g.FirstName || ' ' || g.LastName AS FullName,
    COUNT(b.BookingID) AS BookingCount
FROM Guests g
JOIN Bookings b ON g.GuestID = b.GuestID
GROUP BY g.GuestID, g.FirstName, g.LastName
ORDER BY BookingCount DESC
LIMIT 5;
