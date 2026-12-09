-- liquibase formatted sql
-- changeset DGrushetskiy:h2-1.0.0
-- comment Целевое состояние схемы для тестового профиля h2
-- Это не история миграций: база in-memory создаётся с нуля, поэтому один changeset
-- описывает итоговую структуру PostgreSQL-схемы в диалекте H2 2.5.
-- H2 не переключает схему соединения для SQL-changeset, поэтому все объекты явно
-- квалифицированы схемой main: иначе они попадали бы в PUBLIC, а не в main.

-- Последовательности: INCREMENT BY совпадает с jdbc.batch_size и allocationSize (100)
CREATE SEQUENCE IF NOT EXISTS main.contacts_id_seq START WITH 1 INCREMENT BY 100;
CREATE SEQUENCE IF NOT EXISTS main.phones_id_seq START WITH 1 INCREMENT BY 100;

-- Таблица контактов: телефонные колонки уже вынесены в phones
CREATE TABLE IF NOT EXISTS main.contacts
(
    id          BIGINT DEFAULT NEXT VALUE FOR main.contacts_id_seq NOT NULL,
    created_at  TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by  VARCHAR(100),
    updated_at  TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    changed_by  VARCHAR(100),
    active      BOOLEAN DEFAULT TRUE NOT NULL,
    public_id   UUID DEFAULT RANDOM_UUID() NOT NULL,
    first_name  VARCHAR(200) NOT NULL,
    last_name   VARCHAR(200) NOT NULL,
    email       VARCHAR(255),
    company     VARCHAR(255),
    position    VARCHAR(255),
    birthday    DATE,
    address     VARCHAR(512),
    description TEXT,

    CONSTRAINT contacts_pkey PRIMARY KEY (id),
    CONSTRAINT idx_contact_public_id_unq UNIQUE (public_id)
);

-- Таблица телефонов: один контакт — много номеров
CREATE TABLE IF NOT EXISTS main.phones
(
    id         BIGINT DEFAULT NEXT VALUE FOR main.phones_id_seq NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by VARCHAR(100),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    changed_by VARCHAR(100),
    active     BOOLEAN DEFAULT TRUE NOT NULL,
    public_id  UUID DEFAULT RANDOM_UUID() NOT NULL,
    contact_id BIGINT NOT NULL,
    phone      VARCHAR(32) NOT NULL,
    is_primary BOOLEAN DEFAULT FALSE NOT NULL,

    CONSTRAINT phones_pkey PRIMARY KEY (id),
    CONSTRAINT idx_phones_public_id_unq UNIQUE (public_id),
    CONSTRAINT idx_phones_contact_phone_unq UNIQUE (contact_id, phone),
    CONSTRAINT phones_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES main.contacts (id)
);

CREATE INDEX IF NOT EXISTS main.idx_phones_contact_id ON main.phones (contact_id);

-- Не более одного активного основного номера у контакта на PostgreSQL обеспечивает
-- частичный уникальный индекс ON phones (contact_id) WHERE is_primary AND active
-- (changeset 1.0.2). H2 частичные индексы не поддерживает, поэтому этот инвариант
-- на профиле h2 не проверяется — он остаётся под контролем PostgreSQL.

-- rollback DROP TABLE IF EXISTS main.phones CASCADE;
-- rollback DROP TABLE IF EXISTS main.contacts CASCADE;
-- rollback DROP SEQUENCE IF EXISTS main.phones_id_seq;
-- rollback DROP SEQUENCE IF EXISTS main.contacts_id_seq;
