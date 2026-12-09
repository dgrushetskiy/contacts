# Tasks

## 1. H2-changelog

- [x] 1.1 Создать `src/main/resources/db/h2/db.changelog-master-h2.yaml`, подключающий
  `v1.0/h2-1.0.0-init_schema.sql` с `relativeToChangelogFile: true`.
  Проверка: мастер содержит один `include`, путь резолвится относительно каталога `db/h2`.
- [x] 1.2 Создать `db/h2/v1.0/h2-1.0.0-init_schema.sql`: заголовок `-- liquibase formatted sql`,
  changeset `DGrushetskiy:h2-1.0.0`, без `--dbms postgresql`, блок `-- rollback`.
  Проверка: заголовок и changeset на месте, `--dbms` отсутствует, rollback удаляет таблицы
  и последовательности.
- [x] 1.3 Описать DDL в H2-диалекте: последовательности с `INCREMENT BY 100`, `contacts` без
  `phone_primary`/`phone_secondary`, `phones` с FK на `contacts`, уникальность `public_id`
  и `(contact_id, phone)`, индекс `idx_phones_contact_id`. `TIMESTAMPTZ` записать как
  `TIMESTAMP WITH TIME ZONE`, `gen_random_uuid()` — как `RANDOM_UUID()`, `nextval` — как
  `NEXT VALUE FOR`. Частичный индекс не создавать, причину записать комментарием.
  Проверка: в файле нет `TIMESTAMPTZ`, `gen_random_uuid` и `nextval`; набор колонок совпадает
  с целевым состоянием PostgreSQL.

## 2. Профиль h2

- [x] 2.1 В `application-h2.yml` задать литеральные `change-log: classpath:db/h2/db.changelog-master-h2.yaml`,
  `liquibase-schema: main`, `default-schema: main`; убрать плейсхолдеры `CHANGE_LOG_PATH`
  и `DB_LIQUIBASE_SCHEMA`.
  Проверка: в профиле нет упоминаний `CHANGE_LOG_PATH` и `DB_LIQUIBASE_SCHEMA`, путь указывает
  на H2-мастер.
- [x] 2.2 Убедиться, что `.env` не перекрывает параметры профиля.
  Проверка: при запуске с профилем `h2` в логе Liquibase фигурирует `db/h2/...`, а
  `DATABASECHANGELOG` создаётся в схеме `MAIN`.

## 3. Проверка профиля h2

- [x] 3.1 Прогнать `SPRING_PROFILES_ACTIVE=h2 ./mvnw verify`.
  Проверка: сборка зелёная, контекст поднимается, в логе применён changeset `h2-1.0.0`.
- [x] 3.2 Сверить структуру H2 с PostgreSQL.
  Проверка: колонки и ограничения `contacts` и `phones` совпадают, кроме частичного индекса
  `idx_phones_primary_unq` — его в H2 нет.
- [x] 3.3 Убедиться, что профиль `postgresql` не затронут.
  Проверка: `git status` не показывает изменений в `db/changelog/` и `db/db.changelog-master.yaml`.

## Примечание

- При сверке (3.2) выяснилось, что Liquibase не переключает схему соединения H2 для
  SQL-changeset, и объекты без квалификатора попадали в `PUBLIC`. Объекты H2-changelog
  теперь явно квалифицированы схемой `main`, это отражено в `design.md` (D4).
- `SPRING_PROFILES_ACTIVE=h2 ./mvnw verify` проходит; PostgreSQL-файлы и мастер
  `db.changelog-master.yaml` не изменялись.
