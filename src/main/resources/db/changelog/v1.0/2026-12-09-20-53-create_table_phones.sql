-- liquibase formatted sql
-- changeset DGrushetskiy:1.0.2
-- comment Создание таблицы телефонов контакта (связь один-ко-многим)
-- dbms postgresql

-- Последовательность для генерации ID
-- INCREMENT BY должен совпадать с allocationSize в Hibernate и jdbc.batch_size (сейчас 100)
CREATE SEQUENCE IF NOT EXISTS phones_id_seq START WITH 1 INCREMENT BY 100;

-- Таблица телефонов: один контакт — много номеров
CREATE TABLE IF NOT EXISTS phones
(
    id         BIGINT PRIMARY KEY   DEFAULT nextval('phones_id_seq'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by VARCHAR(100),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    changed_by VARCHAR(100),
    active     BOOLEAN     NOT NULL DEFAULT TRUE,
    public_id  UUID        NOT NULL DEFAULT gen_random_uuid(),
    contact_id BIGINT      NOT NULL REFERENCES contacts (id),
    phone      VARCHAR(32) NOT NULL,
    is_primary BOOLEAN     NOT NULL DEFAULT FALSE,

    -- Уникальный идентификатор для межсервисного обмена
    CONSTRAINT idx_phones_public_id_unq UNIQUE (public_id),

    -- Один и тот же номер не дублируется в пределах контакта
    CONSTRAINT idx_phones_contact_phone_unq UNIQUE (contact_id, phone)
);

-- Индекс по внешнему ключу: PostgreSQL не создаёт его автоматически
CREATE INDEX IF NOT EXISTS idx_phones_contact_id ON phones (contact_id);

-- Не более одного активного основного номера у контакта.
-- Предикат включает active: иначе логически удалённый основной номер занял бы слот
-- и новый основной добавить было бы нельзя.
CREATE UNIQUE INDEX IF NOT EXISTS idx_phones_primary_unq
    ON phones (contact_id)
    WHERE is_primary AND active;

-- rollback DROP TABLE IF EXISTS phones CASCADE;
-- rollback DROP SEQUENCE IF EXISTS phones_id_seq;
