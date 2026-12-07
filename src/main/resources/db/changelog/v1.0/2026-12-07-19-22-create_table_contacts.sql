-- liquibase formatted sql
-- changeset DGrushetskiy:1.0.1

-- Создание последовательности для генерации ID (если не существует)
-- В вашем Liquibase скрипте
CREATE SEQUENCE IF NOT EXISTS contacts_id_seq START WITH 1 INCREMENT BY 100;

-- Создание таблицы contacts с использованием UUID и стандартными аудит-полями
CREATE TABLE IF NOT EXISTS contacts
(
    id         BIGINT PRIMARY KEY    DEFAULT nextval('contacts_id_seq'),
    created_at TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    created_by VARCHAR(100),
    updated_at TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    changed_by VARCHAR(100),
    active     BOOLEAN      NOT NULL DEFAULT TRUE,
    public_id  UUID         NOT NULL DEFAULT gen_random_uuid(),
    first_name VARCHAR(200) NOT NULL,
    last_name  VARCHAR(200) NOT NULL,
    phone_primary VARCHAR(32) NOT NULL,
    phone_secondary VARCHAR(32),
    email VARCHAR(255),
    company VARCHAR(255),
    position VARCHAR(255),
    birthday DATE,
    address VARCHAR(512),
    description TEXT,

    -- Уникальный индекс по public_id
    CONSTRAINT idx_contact_public_id_unq UNIQUE (public_id)
);

-- rollback DROP SEQUENCE IF EXISTS contacts_id_seq;
-- rollback DROP TABLE contacts CASCADE;