-- Schema initialisation for the managed PostgreSQL database (run from VS Code PostgreSQL extension).
-- The Flask app also creates these tables automatically on start-up (db.create_all()).

CREATE TABLE IF NOT EXISTS pizza (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    description VARCHAR(200) NOT NULL,
    price FLOAT NOT NULL
);

CREATE TABLE IF NOT EXISTS topping (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    price FLOAT NOT NULL
);

CREATE TABLE IF NOT EXISTS "order" (
    id SERIAL PRIMARY KEY,
    pizza_name VARCHAR(50) NOT NULL,
    toppings VARCHAR(300) NOT NULL DEFAULT '',
    total FLOAT NOT NULL,
    created_at TIMESTAMP DEFAULT now()
);

INSERT INTO pizza (name, description, price)
SELECT * FROM (VALUES
    ('Margherita', 'Tomato sauce, mozzarella cheese, fresh basil', 25.0),
    ('Pepperoni', 'Tomato sauce, mozzarella cheese, spicy pepperoni salami', 32.0),
    ('Capricciosa', 'Tomato sauce, mozzarella cheese, mushrooms, ham', 34.0),
    ('Hawaiian', 'Tomato sauce, mozzarella cheese, ham, pineapple', 30.0)
) AS v(name, description, price)
WHERE NOT EXISTS (SELECT 1 FROM pizza);

INSERT INTO topping (name, price)
SELECT * FROM (VALUES
    ('Extra cheese', 5.0),
    ('Garlic sauce', 3.0),
    ('Jalapeno peppers', 4.0),
    ('Mushrooms', 4.0)
) AS v(name, price)
WHERE NOT EXISTS (SELECT 1 FROM topping);

SELECT * FROM pizza;
