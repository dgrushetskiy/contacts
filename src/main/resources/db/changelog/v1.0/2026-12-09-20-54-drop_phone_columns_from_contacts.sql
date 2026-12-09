-- liquibase formatted sql
-- changeset DGrushetskiy:1.0.3
-- comment Удаление телефонных колонок из contacts: номера вынесены в phones
-- dbms postgresql

-- Сначала nullable-колонка, затем NOT NULL
ALTER TABLE contacts DROP COLUMN IF EXISTS phone_secondary;

ALTER TABLE contacts DROP COLUMN IF EXISTS phone_primary;

-- Откат восстанавливает колонки в исходном виде, но NOT NULL на непустой таблице
-- выполниться не может: данные не переносятся, восстанавливать их нечем.
-- rollback ALTER TABLE contacts ADD COLUMN phone_primary VARCHAR(32) NOT NULL;
-- rollback ALTER TABLE contacts ADD COLUMN phone_secondary VARCHAR(32);
