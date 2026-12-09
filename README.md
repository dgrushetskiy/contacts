# Контакты

Сервис «Контакты» — MVP телефонной книги пользователя. Бэкенд: Spring Boot 4.2 / Java 25 /
PostgreSQL 18 / Liquibase 5 / Maven Wrapper.

## Требования

- JDK 25
- Docker Desktop (для PostgreSQL и Liquibase)
- Maven Wrapper в комплекте — отдельный Maven ставить не нужно

## Запуск приложения

### 1. Поднять базу данных

```bash
docker compose up -d
docker compose ps
```

- PostgreSQL: `127.0.0.1:65432` (порт из `.env`, `POSTGRES_PORT`)
- pgAdmin: `127.0.0.1:30001` (`PG_ADMIN_PORT`)

```bash
docker compose logs -f postgres   # логи БД
docker compose down               # остановить, данные в volume postgres_data сохраняются
docker compose down -v            # остановить и удалить данные БД
```

### 2. Выбрать профиль и запустить

Параметры подключения и активный профиль заданы в `.env`. Файл подключается через
`spring.config.import` (`optional:file:./.env[.properties]`) и перекрывает значения из
`application.yaml`, поэтому профиль выбирается переменной окружения, а не правкой yml.

**postgresql** (то, что указано в `.env`, `SPRING_PROFILES_ACTIVE=postgresql`):

```bash
./mvnw spring-boot:run
# или явно:
SPRING_PROFILES_ACTIVE=postgresql ./mvnw spring-boot:run
```

Windows (cmd / PowerShell):

```powershell
mvnw.cmd spring-boot:run
$env:SPRING_PROFILES_ACTIVE="postgresql"; ./mvnw.cmd spring-boot:run
```

Порт приложения — `SERVER_PORT` из `.env` (15001), то есть `http://localhost:15001`.

**h2** (in-memory, схема создаётся при старте):

```bash
SPRING_PROFILES_ACTIVE=h2 ./mvnw spring-boot:run
```

```powershell
$env:SPRING_PROFILES_ACTIVE="h2"; ./mvnw.cmd spring-boot:run
```

> Сейчас профиль `h2` не поднимается: changeset `1.0.1` содержит DDL, который H2 не принимает,
> а `.env` подставляет схему `liquibase_schema`, которой в in-memory H2 нет. Исправление
> вынесено в `openspec/changes/fix-h2-profile`.

### 3. Проверки

```bash
./mvnw test                       # юнит-тесты
./mvnw verify                     # полная сборка с проверками
SPRING_PROFILES_ACTIVE=h2 ./mvnw verify   # проверка на H2 (после fix-h2-profile)
```

## Миграции Liquibase

Приложение применяет миграции при старте: `LIQUIBASE_ENABLED=true`,
`CHANGE_LOG_PATH=classpath:db/db.changelog-master.yaml`. Мастер
`src/main/resources/db/db.changelog-master.yaml` подключает
`db/changelog/changelog-v1.0-cumulative.yml`, а тот — файлы `db/changelog/v1.0/*.sql`.

Служебная таблица `DATABASECHANGELOG` лежит в схеме `liquibase_schema`, таблицы приложения —
в `main` (задано в `.env`: `DB_SCHEMA`, `DB_LIQUIBASE_SCHEMA`).

Ручной запуск Liquibase — образ `liquibase/liquibase:5.0.4` в сети compose. Общие параметры
во всех командах ниже:

```bash
docker run --rm --network contacts_default \
  -v "D:/ProjectBE/java-course/contacts/src/main/resources/db:/liquibase/changelog:ro" \
  -v "D:/_MAVEN_LOCAL_REPOSITORY/org/postgresql/postgresql/42.7.15/postgresql-42.7.15.jar:/liquibase/lib/postgresql.jar:ro" \
  liquibase/liquibase:5.0.4 \
  --url=jdbc:postgresql://postgres:5432/contacts_db --username=root --password=root \
  --search-path=/liquibase/changelog --changelog-file=db.changelog-master.yaml \
  --liquibase-schema-name=liquibase_schema --default-schema-name=main \
  update
```

### Развёртывание (update)

Команда выше с подкомандой `update` применяет все неприменённые changeset.

### Откат (rollback-count)

То же самое, но подкоманда откатывает N последних применённых changeset:

```bash
docker run --rm --network contacts_default \
  -v "D:/ProjectBE/java-course/contacts/src/main/resources/db:/liquibase/changelog:ro" \
  -v "D:/_MAVEN_LOCAL_REPOSITORY/org/postgresql/postgresql/42.7.15/postgresql-42.7.15.jar:/liquibase/lib/postgresql.jar:ro" \
  liquibase/liquibase:5.0.4 \
  --url=jdbc:postgresql://postgres:5432/contacts_db --username=root --password=root \
  --search-path=/liquibase/changelog --changelog-file=db.changelog-master.yaml \
  --liquibase-schema-name=liquibase_schema --default-schema-name=main \
  rollback-count --count=1
```

### Проверка состояния

```bash
docker exec contacts-postgres-1 psql -U postgres -d contacts_db \
  -c "SELECT orderexecuted, id, exectype FROM liquibase_schema.databasechangelog ORDER BY orderexecuted;"
```

### Нюансы

- Образ `liquibase/liquibase:5.0.4` не содержит JDBC-драйвер PostgreSQL — драйвер
  монтируется из локального Maven-репозитория. Версия берётся из `pom.xml`
  (`postgresql.version`), путь — из `settings.xml` (`<localRepository>`).
- В Liquibase 5 флаги называются `--liquibase-schema-name` и `--default-schema-name`;
  старые `--liquibase-schema` / `--default-schema` не принимаются.
- `--search-path` обязателен, иначе относительный `--changelog-file` не находится.
- В Git Bash на Windows пути `D:/...` в `-v` требуют `MSYS_NO_PATHCONV=1`
  (в PowerShell/cmd — без изменений).
- Сеть `contacts_default` появляется после `docker compose up -d`; имя хоста БД внутри
  сети — `postgres`.
- `rollback-count 1` откатывает `1.0.3` — возвращает в `contacts` колонку
  `phone_primary VARCHAR(32) NOT NULL`. На непустой таблице откат упадёт, поэтому проверять
  его нужно на пустой или отдельной БД.
- Откат идёт в обратном порядке применения; число N считайте по содержимому
  `DATABASECHANGELOG`.
- Для чистой БД должны существовать роль и схемы, указанные в `.env` (`root`, `main`,
  `liquibase_schema`):

  ```bash
  docker exec contacts-postgres-1 psql -U postgres -d contacts_db \
    -c "CREATE ROLE root LOGIN PASSWORD 'root' SUPERUSER;"
  docker exec contacts-postgres-1 psql -U postgres -d contacts_db \
    -c "CREATE SCHEMA IF NOT EXISTS main AUTHORIZATION root;"
  docker exec contacts-postgres-1 psql -U postgres -d contacts_db \
    -c "CREATE SCHEMA IF NOT EXISTS liquibase_schema AUTHORIZATION root;"
  ```

## OpenSpec: контекст для агента

Скелет папки `openspec/context/` для пилота, плюс настроенный `config.yaml`.

### Куда класть

Доложите папку `context/` и файл `config.yaml` в свою существующую `openspec/` (ту, что
создал `openspec init`). НЕ заменяйте `openspec/` целиком — там уже лежат `specs/` и
`changes/`, их трогать нельзя. Архивный `config.yaml` заменяет дефолтный от init — это
нормально, в нем уже прописана работа с контекстом.

### Что дальше

В каждом файле сверху подсказка, что класть; удалите ее после заполнения. Минимум для
старта: 01, 02, 04, 05, 07, failure-log. В `config.yaml` подставьте `[название]` и `[стек]`
под свой продукт.

Как формировать файлы (интервью с агентом) и подключение — см. статью, Часть 4.
