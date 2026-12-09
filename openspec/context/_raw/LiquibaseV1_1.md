
# Инструкция по использованию Liquibase

### Чек-лист 
- [ ] Файл помещен в папку нужной версии (v1.0/, v2.1/)
- [ ] Имя файла следует шаблону: дата-номер-тип-описание.расширение
- [ ] Файл добавлен в кумулятивный changelog своей версии
- [ ] Указаны id (уникальный), author (ФИО) и версия (1.0.0)
- [ ] Для SQL файлов указана целевая СУБД (--dbms)
- [ ] Присутствует операция rollback для отката
- [ ] Новые колонки nullable или имеют default значение
- [ ] Нет удаления колонок/таблиц из версии N-1
- [ ] Один changeset содержит одну логическую операцию
- [ ] Нет смешивания DML (данные) и DDL (структура) в одном changeset
- [ ] SQL файлы начинаются с --liquibase formatted sql
- [ ] Изменения идемпотентны (используют IF EXISTS/IF NOT EXISTS)

## Структура каталогов

```
liquibase/changelog
├── changelog.xml                                   # Главный журнал изменений
├── v1.0                                           # Каталог изменений для версии 1.0
│   ├── changelog-v1.0-cumulative.xml               # Кумулятивный файл изменений версии 1.0
│   ├── 20231201-01-M-create_users_table.sql        # Файл с изменениями
│   ├── 20231201-02-M-add_email_to_users.yaml       # Файл с изменениями
├── v1.1                                           # Каталог изменений для версии 1.1
│   ├── changelog-v1.1-cumulative.xml
│   ├── 20231202-01-M-create_roles_table.xml
│   └── ...
```

## 🎯 Обязательные требования

> ⚠️ **Внимание!** Для каждого changeset обязательно указывать:

| Требование | Формат | Пример |
|------------|--------|--------|
| **Версию changeset** | `MAJOR.MINOR.PATCH` | `1.0.1` |
| **ФИО создателя** | Фамилия Имя Отчество | `Ivanov Ivan Ivanovich` |
| **Уникальный ID changeset** | Любая уникальная строка, описывающая операцию | `create-users-table`, `add-email-to-users` |

## 📝 Конвенции именования файлов

| Компонент | Описание | Пример |
|-----------|----------|--------|
| `yyyyMMdd` | Дата создания | `20231201` |
| `NN` | Порядковый номер в день | `01, 02, ...` |
| `T` | Тип изменения | **M** - миграция<br>**D** - данные<br>**R** - откат |
| `название` | Краткое описание на английском | `create_users_table` |
| `формат` | Формат файла | `sql, yaml, xml` |

**Пример имени файла:** `20231201-01-M-create_users_table.sql`

## 🚀 Реализация

### 1. Главный журнал изменений (changelog.xml)

```xml
<?xml version="1.0" encoding="UTF-8"?>
<databaseChangeLog
    xmlns="http://www.liquibase.org/xml/ns/dbchangelog"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
    xsi:schemaLocation="http://www.liquibase.org/xml/ns/dbchangelog
        http://www.liquibase.org/xml/ns/dbchangelog/dbchangelog-4.0.xsd">
    
    <!-- Включение кумулятивных файлов для каждой версии -->
    <include file="v1.0/changelog-v1.0-cumulative.xml" relativeToChangelogFile="true"/>
    <include file="v1.1/changelog-v1.1-cumulative.xml" relativeToChangelogFile="true"/>
    
</databaseChangeLog>
```

### 2. Кумулятивный файл изменений версии

**v1.0/changelog-v1.0-cumulative.xml:**
```xml
<?xml version="1.0" encoding="UTF-8"?>
<databaseChangeLog
    xmlns="http://www.liquibase.org/xml/ns/dbchangelog"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
    xsi:schemaLocation="http://www.liquibase.org/xml/ns/dbchangelog
        http://www.liquibase.org/xml/ns/dbchangelog/dbchangelog-4.0.xsd">
    
    <!-- Включение всех изменений версии 1.0 -->
    <include file="20231201-01-M-create_users_table.sql" relativeToChangelogFile="true"/>
    <include file="20231201-02-M-add_email_to_users.yaml" relativeToChangelogFile="true"/>
    
</databaseChangeLog>
```

### 3. Примеры файлов изменений

#### Формат SQL

>⚠️**Важно:**  Для SQL файлов обязательно указывать целевые СУБД

```sql
--liquibase formatted sql
--changeset Ivanov Ivan Ivanovich:create-users-table
--comment Создание таблицы пользователей
--dbms postgresql

-- Создание последовательности для генерации ID (если не существует)
-- В вашем Liquibase скрипте
CREATE SEQUENCE IF NOT EXISTS users_id_seq START WITH 1 INCREMENT BY 100;

-- Создание таблицы  с использованием UUID и стандартными аудит-полями
CREATE TABLE users (
    id       BIGINT PRIMARY KEY DEFAULT nextval('users_id_seq'),
    created_at TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    created_by VARCHAR(100),
    updated_at TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    changed_by VARCHAR(100),
    active     BOOLEAN      NOT NULL DEFAULT TRUE,
    public_id  UUID         NOT NULL DEFAULT gen_random_uuid(),
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(100) NOT NULL,    
    
    -- Уникальный индекс по public_id
    CONSTRAINT idx_user_public_id_unq UNIQUE (public_id)
);

--rollback DROP TABLE users;
```

#### Формат YAML

**v1.0/20231201-02-M-add_email_to_users.yaml:**
```yaml
databaseChangeLog:
  - changeSet:
      id: add-email-to-users
      author: Petrov Petr Petrovich
      changes:
        - addColumn:
            tableName: users
            columns:
              - column:
                  name: email
                  type: varchar(100)
                  constraints:
                    nullable: true
      rollback:
        - dropColumn:
            tableName: users
            columnName: email
```

#### Формат XML

**v1.1/20231202-01-M-create_roles_table.xml:**
```xml
<?xml version="1.0" encoding="UTF-8"?>
<databaseChangeLog
    xmlns="http://www.liquibase.org/xml/ns/dbchangelog"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
    xsi:schemaLocation="http://www.liquibase.org/xml/ns/dbchangelog
        http://www.liquibase.org/xml/ns/dbchangelog/dbchangelog-4.0.xsd">
    
    <changeSet id="create-roles-table" author="Sidorova Anna Vladimirovna">
        <createTable tableName="roles">
            <column name="id" type="BIGSERIAL">
                <constraints primaryKey="true" nullable="false"/>
            </column>
            <column name="name" type="VARCHAR(50)">
                <constraints nullable="false" unique="true"/>
            </column>
            <column name="description" type="VARCHAR(200)"/>
        </createTable>
        
        <rollback>
            <dropTable tableName="roles"/>
        </rollback>
    </changeSet>
    
</databaseChangeLog>
```

## 🔄 Поддержка версии N-1

### Стратегия поддержки

При работе над новой версией (N) необходимо обеспечивать обратную совместимость с предыдущей версией (N-1).

### Правила для изменений

1. **Новые таблицы и колонки**
   - Новые таблицы должны иметь значения по умолчанию или допускать NULL
   - Новые колонки должны быть nullable или иметь значения по умолчанию

**Пример безопасного добавления колонки:**
```sql
--liquibase formatted sql
--changeset Ivanov Ivan Ivanovich:add-phone-to-users
--comment Добавление nullable колонки для обратной совместимости
--dbms postgresql

ALTER TABLE users ADD COLUMN phone VARCHAR(20) NULL;

--rollback ALTER TABLE users DROP COLUMN phone;
```

2. **Изменение существующих структур**
   - Не удалять колонки/таблицы, используемые в версии N-1
   - Переименование выполнять через добавление новой колонки + миграцию данных

**Пример безопасного переименования:**
```sql
--liquibase formatted sql
--changeset Petrov Petr Petrovich:rename-username-to-login
--comment Безопасное переименование колонки
--dbms postgresql

-- Шаг 1: Добавляем новую колонку
ALTER TABLE users ADD COLUMN user_login VARCHAR(50) NULL;

-- Шаг 2: Копируем данные
UPDATE users SET user_login = username;

--rollback UPDATE users SET username = user_login;
--rollback ALTER TABLE users DROP COLUMN user_login;
```

3. **Миграции данных**
   - Выполнять постепенно, с сохранением обратной совместимости
   - Использовать пакетные обновления для больших объемов данных

### Организация changelog для поддержки N-1

```xml
<!-- Главный changelog.xml -->
<databaseChangeLog>
    <!-- Версия N-1 (текущая продакшен) -->
    <include file="v1.0/changelog-v1.0-cumulative.xml" relativeToChangelogFile="true"/>
    
    <!-- Версия N (разработка) -->
    <include file="v2.0/changelog-v2.0-cumulative.xml" relativeToChangelogFile="true"/>
    
    <!-- Версия N+1 (планирование) -->
    <!-- <include file="v3.0/changelog-v3.0-cumulative.xml" relativeToChangelogFile="true"/> -->
</databaseChangeLog>
```

### Процесс обновления версий

1. **При выпуске версии N:**
   - Заморозить изменения для версии N-1
   - Создать ветку поддержки для N-1 (только critical fixes)
   - Основная разработка переходит на версию N+1

2. **Hotfix для версии N-1:**
   - Создать changeset с уникальным ID
   - Применить изменения к обеим версиям (N-1 и N)

**Пример hotfix changeset:**
```sql
--liquibase formatted sql
--changeset Sidorova Anna Vladimirovna:fix-email-index
--comment Hotfix: исправление индекса для версий 1.x и 2.x
--dbms postgresql

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_users_email_lower 
ON users(LOWER(email));

--rollback DROP INDEX IF EXISTS idx_users_email_lower;
```

## ⚙️ Команды Liquibase

### Базовая настройка
```bash
# Инициализация проекта
liquibase init project

# Обновление базы данных до последней версии
liquibase update

# Просмотр статуса изменений
liquibase status

# Генерация документации
liquibase generate-changelog
```

### Работа с изменениями
```bash
# Применение изменений до определенной версии
liquibase update --changelog-file=changelog.xml

# Применение конкретного changeset
liquibase update --changelog-file=liquibase/changelog/v1.0/changelog-v1.0-cumulative.xml

# Откат изменений
liquibase rollback-count 1

# Проверка синтаксиса changelog
liquibase validate

# Просмотр истории изменений
liquibase history
```

## 🚨 Важные замечания

- Все изменения должны быть идемпотентными
- Не изменять уже примененные changeset'ы
- Тестировать rollback-операции
- Согласовывать изменения схемы БД с командой
- При удалении устаревших колонок/таблиц убедиться, что они не используются в N-1
- Миграции между мажорными версиями должны быть постепенными и обратно совместимыми
- Уникальный ID changeset должен оставаться постоянным на протяжении всего жизненного цикла changeset'а
## 💡 Best Practices

### Обязательные требования
- ✅ **Указывать ФИО создателя в каждом changeset**
- ✅ **Указывать версию в каждом changeset**
- ✅ **Использовать уникальный ID changeset, описывающий операцию**
- ✅ **Для SQL файлов указывать целевую СУБД (dbms)**
- ✅ **Добавлять скрипты так же в папку для pipeline ERP-pipeline/<имя-сервиса>/dbscripts/liquibase/<имя-базы>**
- ✅ **Всегда добавлять rollback-операции**
- ✅ **Обеспечивать обратную совместимость с версией N-1**

### Рекомендуемые практики
- ✅ **Один changeset - одна логическая операция**
- ✅ **Тестировать изменения перед применением**
- ✅ **Использовать последовательную нумерацию версий**
- ✅ **Тестировать миграции на staging-окружении**
- ✅ **Документировать breaking changes**

## ⚠️ Временные требования и известные проблемы

### Liquibase 4.29 

**Известная проблема:** В версии 4.29 присутствует баг, связанный с использованием `setFetchSize()`, который может приводить к блокировкам при выполнении скриптов в формате SQL, если в рамках одного changeset выполняются операции вставки данных в таблицу и последующего удаления столбцов из этой же таблицы.

**Решение:**
- Разделять операции вставки данных и изменения структуры таблицы на разные changeset'ы
- Для сложных операций использовать несколько отдельных changeset'ов
- В критичных случаях - выполнять миграции через отдельные SQL-скрипты вне Liquibase

**Пример проблемного changeset:**
```sql
-- НЕ РЕКОМЕНДУЕТСЯ: может вызвать блокировку в Liquibase 4.29
--changeset author:problematic-changeset
--dbms postgresql

INSERT INTO users (username, email) VALUES ('test', 'test@example.com');
ALTER TABLE users DROP COLUMN phone;  -- Проблемная операция после вставки

-- РЕКОМЕНДУЕМЫЙ ПОДХОД:
-- changeset author:insert-data
INSERT INTO users (username, email) VALUES ('test', 'test@example.com');

-- changeset author:drop-column
ALTER TABLE users DROP COLUMN phone;
```

