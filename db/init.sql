CREATE TABLE products (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL,
    category text NOT NULL,
    price_rub integer NOT NULL CHECK (price_rub >= 0)
);

INSERT INTO products (name, category, price_rub) VALUES
    ('Клавиатура', 'Периферия', 3490),
    ('Мышь', 'Периферия', 2190),
    ('Монитор', 'Дисплеи', 18990),
    ('Сетевой коммутатор', 'Сетевое оборудование', 5990),
    ('Твердотельный накопитель', 'Хранение данных', 7490);
