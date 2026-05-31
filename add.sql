-- Очистка
DECLARE
    PROCEDURE drop_table(tbl_name VARCHAR2) IS
    BEGIN EXECUTE IMMEDIATE 'DROP TABLE ' || tbl_name || ' CASCADE CONSTRAINTS';
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
BEGIN
    drop_table('inventory_logs'); drop_table('supply_requests'); drop_table('medicine_components');
    drop_table('technologies'); drop_table('orders'); drop_table('prescriptions');
    drop_table('customers'); drop_table('medicines'); drop_table('components'); drop_table('audit_log');
END;
/

-- Таблицы
CREATE TABLE customers (
    customer_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name VARCHAR2(255) NOT NULL, phone VARCHAR2(50), address VARCHAR2(255), age NUMBER
);

CREATE TABLE medicines (
    medicine_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR2(255) NOT NULL, type VARCHAR2(50), category VARCHAR2(50), application_type VARCHAR2(50),
    is_compounded CHAR(1) CHECK (is_compounded IN ('Y', 'N')), critical_stock_level NUMBER DEFAULT 0,
    current_stock NUMBER DEFAULT 0, unit_price NUMBER, preparation_time_increase NUMBER DEFAULT 0
);

CREATE TABLE components (
    component_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR2(255) NOT NULL, current_stock NUMBER DEFAULT 0, critical_stock_level NUMBER DEFAULT 0,
    unit_price NUMBER, expiry_date DATE
);

CREATE TABLE prescriptions (
    prescription_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, customer_id NUMBER,
    doctor_name VARCHAR2(255), doctor_signature VARCHAR2(255),
    doctor_seal CHAR(1) CHECK (doctor_seal IN ('Y', 'N')), diagnosis VARCHAR2(255),
    medicine_id NUMBER, quantity_requested NUMBER, application_method VARCHAR2(100),
    issue_date DATE DEFAULT SYSDATE, expiration_date DATE
);

CREATE TABLE technologies (
    tech_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, medicine_id NUMBER,
    preparation_method CLOB, estimated_time_minutes NUMBER
);

CREATE TABLE medicine_components (
    medicine_id NUMBER, component_id NUMBER, quantity_required NUMBER,
    PRIMARY KEY (medicine_id, component_id)
);

CREATE TABLE orders (
    order_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, prescription_id NUMBER, medicine_id NUMBER,
    status VARCHAR2(50) CHECK (status IN ('pending_components', 'in_production', 'ready', 'issued')),
    creation_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP, completion_time TIMESTAMP, pickup_deadline TIMESTAMP,
    reserved_components_reserved CHAR(1) DEFAULT 'N' CHECK (reserved_components_reserved IN ('Y', 'N'))
);

CREATE TABLE supply_requests (
    request_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, order_id NUMBER, component_id NUMBER,
    quantity_needed NUMBER, status VARCHAR2(50) CHECK (status IN ('pending', 'delivered', 'cancelled')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_supplyreq_order FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT fk_supplyreq_component FOREIGN KEY (component_id) REFERENCES components(component_id)
);

CREATE TABLE inventory_logs (
    log_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, component_id NUMBER,
    old_stock NUMBER, new_stock NUMBER, difference NUMBER,
    expiry_check CHAR(1) CHECK (expiry_check IN ('Y', 'N')), logged_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE audit_log (
    log_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, entity_name VARCHAR2(30) NOT NULL,
    operation_type VARCHAR2(10) NOT NULL CHECK (operation_type IN ('INSERT', 'UPDATE', 'DELETE')),
    record_id NUMBER NOT NULL, old_data CLOB, event_date TIMESTAMP DEFAULT SYSTIMESTAMP
);

-- Ключи
ALTER TABLE prescriptions ADD CONSTRAINT fk_presc_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id);
ALTER TABLE prescriptions ADD CONSTRAINT fk_presc_medicine FOREIGN KEY (medicine_id) REFERENCES medicines(medicine_id);
ALTER TABLE technologies ADD CONSTRAINT fk_tech_medicine FOREIGN KEY (medicine_id) REFERENCES medicines(medicine_id);
ALTER TABLE medicine_components ADD CONSTRAINT fk_mc_medicine FOREIGN KEY (medicine_id) REFERENCES medicines(medicine_id);
ALTER TABLE medicine_components ADD CONSTRAINT fk_mc_component FOREIGN KEY (component_id) REFERENCES components(component_id);
ALTER TABLE orders ADD CONSTRAINT fk_order_prescription FOREIGN KEY (prescription_id) REFERENCES prescriptions(prescription_id);
ALTER TABLE orders ADD CONSTRAINT fk_order_medicine FOREIGN KEY (medicine_id) REFERENCES medicines(medicine_id);
ALTER TABLE inventory_logs ADD CONSTRAINT fk_invlog_component FOREIGN KEY (component_id) REFERENCES components(component_id);

-- Клиенты (15 человек)
INSERT INTO customers (full_name, phone, address, age) VALUES ('Иванов Иван Иванович', '+79991234567', 'г. Москва, ул. Ленина, д. 1, кв. 10', 35);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Петрова Мария Сергеевна', '+79997654321', 'г. Москва, пр. Мира, д. 15, кв. 45', 28);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Сидоров Алексей Петрович', '+79991112233', 'г. Санкт-Петербург, Невский пр., д. 25', 42);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Козлова Елена Владимировна', '+79993334455', 'г. Москва, ул. Гагарина, д. 8, кв. 12', 31);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Новиков Дмитрий Александрович', '+79995556677', 'г. Казань, ул. Баумана, д. 12', 45);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Морозова Анна Игоревна', '+79997778899', 'г. Москва, ул. Тверская, д. 5, кв. 78', 26);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Волков Сергей Николаевич', '+79999990011', 'г. Новосибирск, Красный пр., д. 50', 38);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Лебедева Ольга Павловна', '+79991110022', 'г. Москва, ул. Арбат, д. 20, кв. 5', 52);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Соколов Максим Дмитриевич', '+79992223344', 'г. Екатеринбург, ул. Ленина, д. 30', 29);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Павлова Наталья Андреевна', '+79994445566', 'г. Москва, ул. Пушкина, д. 7, кв. 89', 33);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Васильев Игорь Викторович', '+79996667788', 'г. Самара, ул. Молодогвардейская, д. 15', 47);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Кузнецова Татьяна Михайловна', '+79998889900', 'г. Москва, Ленинский пр., д. 40, кв. 120', 41);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Семенов Андрей Владимирович', '+79990001122', 'г. Нижний Новгород, ул. Большая Покровская, д. 22', 36);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Федорова Юлия Сергеевна', '+79993332211', 'г. Москва, ул. Садовая, д. 12, кв. 34', 24);
INSERT INTO customers (full_name, phone, address, age) VALUES ('Григорьев Павел Иванович', '+79995554433', 'г. Ростов-на-Дону, пр. Ворошиловский, д. 18', 55);

-- Компоненты (10 штук)
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Ацетилсалициловая кислота', 150, 20, 45, DATE '2027-06-15');
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Вазелин медицинский', 200, 30, 25, DATE '2028-01-20');
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Трава толокнянки', 80, 10, 120, DATE '2026-09-30');
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Йод спиртовой 5%', 100, 15, 35, DATE '2027-03-10');
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Уголь активированный', 300, 50, 8, DATE '2028-05-25');
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Глицерин', 180, 25, 30, DATE '2027-12-01');
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Спирт этиловый 70%', 250, 40, 50, DATE '2029-01-01');
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Ланолин', 90, 15, 80, DATE '2027-08-15');
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Масло вазелиновое', 120, 20, 40, DATE '2028-04-20');
INSERT INTO components (name, current_stock, critical_stock_level, unit_price, expiry_date) VALUES ('Парафин медицинский', 100, 20, 60, DATE '2028-02-28');

-- Лекарства (15 наименований)
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Аспирин', 'таблетки', 'обезболивающие', 'перорально', 'N', 20, 100, 150, 0);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Мазь от ушибов', 'мазь', 'наружные', 'наружно', 'Y', 10, 30, 280, 15);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Микстура от кашля', 'микстура', 'от кашля', 'перорально', 'Y', 8, 25, 350, 20);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Раствор йода', 'раствор', 'антисептики', 'наружно', 'Y', 15, 50, 90, 5);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Уголь активированный', 'порошок', 'сорбенты', 'перорально', 'Y', 20, 80, 120, 10);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Глицериновая мазь', 'мазь', 'увлажняющие', 'наружно', 'Y', 12, 40, 200, 12);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Спиртовой компресс', 'раствор', 'дезинфицирующие', 'наружно', 'Y', 10, 35, 150, 8);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Ланолиновый крем', 'крем', 'заживляющие', 'наружно', 'Y', 8, 20, 320, 18);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Парафиновая мазь', 'мазь', 'заживляющие', 'наружно', 'Y', 10, 25, 280, 15);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Жаропонижающий сироп', 'сироп', 'жаропонижающие', 'перорально', 'Y', 15, 45, 380, 25);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Успокаивающая микстура', 'микстура', 'седативные', 'перорально', 'Y', 10, 30, 300, 20);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Антисептический гель', 'гель', 'антисептики', 'наружно', 'Y', 12, 35, 250, 10);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Витаминный комплекс', 'таблетки', 'витамины', 'перорально', 'N', 20, 60, 450, 0);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Противовоспалительная мазь', 'мазь', 'противовоспалительные', 'наружно', 'Y', 10, 28, 340, 16);
INSERT INTO medicines (name, type, category, application_type, is_compounded, critical_stock_level, current_stock, unit_price, preparation_time_increase) VALUES 
('Отхаркивающий сироп', 'сироп', 'от кашля', 'перорально', 'Y', 12, 40, 320, 22);

-- Рецепты (12 рецептов от разных врачей)
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(1, 'д-р Айболит', 'Айболит А.А.', 'Y', 'Простуда, высокая температура', 10, 1, 'по 1 чайной ложке 3 раза в день после еды', DATE '2026-05-15', DATE '2026-05-25');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(2, 'д-р Хаус', 'Хаус Г.', 'Y', 'Ушиб мягких тканей', 2, 2, 'наносить тонким слоем 2 раза в день', DATE '2026-05-16', DATE '2026-05-30');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(3, 'д-р Пилин', 'Пилин П.П.', 'Y', 'Отравление пищевое', 5, 1, 'по 1 пакетику 3 раза в день', DATE '2026-05-17', DATE '2026-05-24');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(4, 'д-р Смирнова', 'Смирнова Е.В.', 'Y', 'Бронхит острый', 3, 1, 'по 1 столовой ложке 3 раза в день', DATE '2026-05-18', DATE '2026-05-28');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(5, 'д-р Ковалев', 'Ковалев А.М.', 'Y', 'Порез, обработка раны', 4, 1, 'обрабатывать рану 2 раза в день', DATE '2026-05-19', DATE '2026-06-02');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(6, 'д-р Айболит', 'Айболит А.А.', 'Y', 'Сухость кожи, дерматит', 6, 1, 'наносить на пораженные участки 3 раза в день', DATE '2026-05-20', DATE '2026-06-03');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(7, 'д-р Васильева', 'Васильева О.Н.', 'Y', 'ОРВИ, кашель', 15, 1, 'по 10 мл 3 раза в день', DATE '2026-05-21', DATE '2026-05-31');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(8, 'д-р Петров', 'Петров И.С.', 'Y', 'Бессонница, стресс', 11, 1, 'по 1 столовой ложке перед сном', DATE '2026-05-22', DATE '2026-06-05');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(9, 'д-р Сидорова', 'Сидорова М.А.', 'Y', 'Обработка рук', 12, 2, 'наносить на кожу рук по мере необходимости', DATE '2026-05-23', DATE '2026-06-06');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(10, 'д-р Айболит', 'Айболит А.А.', 'Y', 'Авитаминоз', 13, 1, 'по 1 таблетке 2 раза в день после еды', DATE '2026-05-24', DATE '2026-06-07');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(11, 'д-р Николаев', 'Николаев Д.В.', 'Y', 'Воспаление суставов', 14, 1, 'наносить на суставы 2 раза в день', DATE '2026-05-25', DATE '2026-06-08');
INSERT INTO prescriptions (customer_id, doctor_name, doctor_signature, doctor_seal, diagnosis, medicine_id, quantity_requested, application_method, issue_date, expiration_date) VALUES 
(12, 'д-р Хаус', 'Хаус Г.', 'Y', 'Головная боль', 1, 1, 'по 1 таблетке при необходимости', DATE '2026-05-26', DATE '2026-06-09');

-- Технологии приготовления
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (2, 'Смешать вазелин с ланолином в пропорции 2:1. Добавить измельченную траву толокнянки. Тщательно перемешать до однородной массы.', 15);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (3, 'Смешать глицерин с экстрактом травы. Дать настояться 2 часа. Процедить через марлю. Разлить по флаконам.', 20);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (4, 'Развести йод в спирте до концентрации 5%. Добавить дистиллированную воду. Перемешать. Разлить во флаконы по 10 мл.', 5);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (5, 'Измельчить активированный уголь до состояния порошка. Смешать с глицерином. Расфасовать по пакетикам по 1 г.', 10);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (6, 'Смешать глицерин с вазелином в пропорции 1:1. Добавить масло вазелиновое. Нагреть на водяной бане до растворения. Охладить.', 12);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (7, 'Развести спирт до 70% концентрации. Добавить глицерин. Перемешать. Разлить во флаконы.', 8);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (8, 'Растопить ланолин на водяной бане. Добавить вазелин. Перемешать до однородности. Охладить, взбивая.', 18);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (9, 'Растопить парафин. Добавить вазелиновое масло. Перемешать. Охладить до 40°C. Добавить ланолин.', 15);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (10, 'Смешать сироп сахарный с экстрактом жаропонижающих трав. Добавить лимонную кислоту. Прокипятить 5 минут. Охладить.', 25);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (11, 'Смешать настойку валерианы с пустырником. Добавить мятное масло. Дать настояться 1 час. Процедить.', 20);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (12, 'Смешать карбомер с водой. Добавить спирт. Перемешать до образования геля. Добавить антисептик.', 10);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (14, 'Смешать диклофенак с ланолином. Добавить вазелин. Тщательно перемешать. Охладить.', 16);
INSERT INTO technologies (medicine_id, preparation_method, estimated_time_minutes) VALUES (15, 'Смешать экстракт корня солодки с сахарным сиропом. Добавить экстракт алтея. Прокипятить 10 минут. Охладить.', 22);

-- Состав лекарств
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (2, 2, 10);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (2, 3, 5);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (2, 8, 3);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (3, 6, 8);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (3, 3, 6);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (4, 4, 5);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (4, 7, 10);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (5, 5, 10);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (5, 6, 2);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (6, 6, 10);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (6, 2, 5);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (6, 9, 5);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (7, 7, 15);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (7, 6, 3);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (8, 8, 10);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (8, 2, 8);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (9, 10, 10);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (9, 9, 5);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (11, 7, 5);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (11, 6, 3);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (12, 7, 10);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (12, 6, 5);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (14, 8, 8);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (14, 2, 10);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (15, 6, 10);
INSERT INTO medicine_components (medicine_id, component_id, quantity_required) VALUES (15, 3, 5);

-- Заказы
INSERT INTO orders (prescription_id, medicine_id, status, pickup_deadline) VALUES (1, 10, 'in_production', TIMESTAMP '2026-05-22 18:00:00');
INSERT INTO orders (prescription_id, medicine_id, status, pickup_deadline) VALUES (2, 2, 'ready', TIMESTAMP '2026-05-21 15:00:00');
INSERT INTO orders (prescription_id, medicine_id, status, pickup_deadline) VALUES (3, 5, 'pending_components', TIMESTAMP '2026-05-23 10:00:00');
INSERT INTO orders (prescription_id, medicine_id, status, pickup_deadline) VALUES (4, 3, 'in_production', TIMESTAMP '2026-05-24 16:00:00');
INSERT INTO orders (prescription_id, medicine_id, status, pickup_deadline) VALUES (5, 4, 'ready', TIMESTAMP '2026-05-22 12:00:00');
INSERT INTO orders (prescription_id, medicine_id, status, pickup_deadline) VALUES (6, 6, 'pending_components', TIMESTAMP '2026-05-25 14:00:00');
INSERT INTO orders (prescription_id, medicine_id, status, pickup_deadline) VALUES (7, 15, 'in_production', TIMESTAMP '2026-05-26 17:00:00');
INSERT INTO orders (prescription_id, medicine_id, status, pickup_deadline) VALUES (8, 11, 'ready', TIMESTAMP '2026-05-23 11:00:00');

-- Запросы на поставку
INSERT INTO supply_requests (order_id, component_id, quantity_needed, status) VALUES (3, 5, 50, 'pending');
INSERT INTO supply_requests (order_id, component_id, quantity_needed, status) VALUES (6, 6, 30, 'pending');
INSERT INTO supply_requests (order_id, component_id, quantity_needed, status) VALUES (6, 2, 40, 'delivered');

COMMIT;