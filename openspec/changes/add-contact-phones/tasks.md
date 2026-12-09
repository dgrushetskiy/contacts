# Tasks

## 1. Миграция: таблица `phones`

- [x] 1.1 Создать `src/main/resources/db/changelog/v1.0/<дата-время>-create_table_phones.sql`
  с заголовком `-- liquibase formatted sql`, changeset `1.0.2`, `--dbms postgresql`
  и блоком `-- rollback`. Проверка: файл начинается с заголовка, changeset и `--dbms`
  присутствуют, rollback удаляет таблицу и последовательность.
- [x] 1.2 Добавить `CREATE SEQUENCE IF NOT EXISTS phones_id_seq START WITH 1 INCREMENT BY 100`
  и `CREATE TABLE IF NOT EXISTS phones` с колонками `id`, `public_id`, `contact_id`,
  `phone`, `is_primary`, аудит-блоком и `UNIQUE (public_id)`.
  Проверка: набор колонок совпадает с `design.md` (D2), `public_id` и аудит-поля
  не отличаются от `contacts`.
- [x] 1.3 Добавить `contact_id BIGINT NOT NULL REFERENCES contacts(id)`, уникальность
  `(contact_id, phone)` и индекс `idx_phones_contact_id`.
  Проверка: в файле есть FK, составной уникальный ключ и индекс по `contact_id`.
- [x] 1.4 Добавить частичный уникальный индекс
  `ON phones(contact_id) WHERE is_primary AND active`. Проверка: предикат содержит
  и `is_primary`, и `active` — без `active` удалённый основной номер занял бы слот.

## 2. Миграция: удаление телефонных колонок

- [x] 2.1 Создать `v1.0/<дата-время>-drop_phone_columns_from_contacts.sql` с changeset
  `1.0.3` и `--dbms postgresql`: `DROP COLUMN IF EXISTS phone_secondary`, затем
  `phone_primary`. Проверка: колонки удаляются отдельными операторами в этом порядке,
  rollback возвращает обе, оговорка про `NOT NULL` на непустой таблице записана
  в комментарии.
- [x] 2.2 Подключить оба файла в `changelog-v1.0-cumulative.yml` после существующей
  миграции `contacts`, в порядке create → drop. Проверка: порядок `include` совпадает
  с порядком изменений; `openspec`-изменение не затрагивает `db.changelog-master.yaml`.

## 3. Проверка на PostgreSQL

- [x] 3.1 Поднять окружение и применить миграции:
  `docker compose up -d`, затем запуск приложения с профилем `postgresql`.
  Проверка: приложение стартует, `DATABASECHANGELOG` содержит `1.0.2` и `1.0.3`
  в статусе EXECUTED.
- [x] 3.2 Проверить структуру: `\d phones` в контейнере. Проверка: видны PK,
  FK на `contacts`, уникальные индексы и индекс по `contact_id`; в `\d contacts`
  колонок `phone_primary` и `phone_secondary` нет.
- [x] 3.3 Проверить ограничения запросами: второй активный основной номер и повтор
  того же номера у контакта должны отклоняться, номер без существующего контакта —
  тоже. Проверка: три запроса завершаются ошибкой нарушения ограничения.
- [x] 3.4 Проверить откат: `liquibase rollback-count 1`. Проверка: удалён changeset
  `1.0.3`, колонки вернулись; повторный `update` возвращает схему в целевое состояние.

## 4. Проверка профиля H2

- [ ] 4.1 Прогнать `./mvnw verify` с принудительным профилем `h2`
  (`SPRING_PROFILES_ACTIVE=h2`). Проверка: контекст поднимается, миграции не падают —
  changeset с `--dbms postgresql` пропускается, чек-лист из `04-engineering-standards.md`
  зафиксирован как известное ограничение профиля.

## Как проверялся откат (3.4)

Откат выполнен в отдельной БД `rollback_check` в том же контейнере PostgreSQL 18.1:
миграции `1.0.1`–`1.0.3` применены, затем `rollback-count --count=1`. Отдельная БД
понадобилась потому, что в `contacts_db` есть тестовая строка, и откат `1.0.3` упал бы
на `phone_primary NOT NULL`. Результат: из `DATABASECHANGELOG` пропал `1.0.3`, колонки
`phone_primary` и `phone_secondary` вернулись, `phones` осталась; повторный `update`
применил `1.0.3` заново и снова удалил колонки. БД `rollback_check` удалена.

## Оставшийся блокер

- **4.1** — профиль `h2` ломается на changeset `1.0.1` независимо от этого изменения:
  `BIGINT PRIMARY KEY DEFAULT nextval(...)` даёт синтаксическую ошибку H2 2.5.252,
  в том числе в режиме `MODE=PostgreSQL`. Дополнительно `DB_LIQUIBASE_SCHEMA=liquibase_schema`
  из `.env` перекрывает профиль, и схема `liquibase_schema` в H2 не создаётся.
  Правка `1.0.1` запрещена (применённый changeset), поэтому проверка вынесена
  в отдельное изменение `fix-h2-profile`.
