# Design

## Context

Мотивация — в `proposal.md`. Факты, определяющие подход:

- `contacts`: `id BIGINT PRIMARY KEY DEFAULT nextval('contacts_id_seq')`, аудит
  (`created_at`/`updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()`, `created_by`/`changed_by`),
  `active BOOLEAN NOT NULL DEFAULT TRUE`, `public_id UUID NOT NULL DEFAULT gen_random_uuid()`,
  имя и фамилия обязательны, остальные поля nullable.
- `phones`: та же аудит-структура плюс `contact_id BIGINT NOT NULL REFERENCES contacts(id)`,
  `phone VARCHAR(32) NOT NULL`, `is_primary BOOLEAN NOT NULL DEFAULT FALSE`, уникальность
  `(public_id)` и `(contact_id, phone)`, индекс по `contact_id`, частичный уникальный индекс
  основного номера.
- Последовательности `INCREMENT BY 100`; `jdbc.batch_size` в профиле PostgreSQL—100.
- `07-anti-patterns.md`: `DEFAULT NOW()`/`gen_random_uuid()` против Hibernate—сущность
  отправит `NULL` в NOT NULL-колонку, если стратегию не задать.
- Профиль `h2` использует собственный changelog и не поддерживает частичные индексы.

## Goals / Non-Goals

**Goals:**

- Маппинг сущностей на существующую схему без её изменения.
- Корректная генерация идентификаторов и аудит-полей при вставке через Hibernate.
- Репозитории с выборками по `public_id` и активным записям, телефоны контакта.
- Тесты персистентности, удерживающие гейт покрытия 80%.

**Non-Goals:**

- Сервисный слой, API, DTO и мапперы.
- Поле видимости и владелец контакта—их нет в схеме.
- Физическое удаление и каскадные удаления.
- Изменение миграций.

## Decisions

**D1. Идентификатор—стратегия SEQUENCE с `allocationSize = 100`.**
`@GeneratedValue(strategy = SEQUENCE)` + `@SequenceGenerator(sequenceName = "contacts_id_seq",
allocationSize = 100)` (и `phones_id_seq` для телефонов). Число обязано совпадать
с `INCREMENT BY` последовательности и `jdbc.batch_size`: иначе Hibernate резервирует блок
другого размера, и появляются лишние обращения к БД или повторные id.

**D2. Аудит-поля заполняются Hibernate, `public_id`—в коде.**
`created_at`/`updated_at`—`@CreationTimestamp`/`@UpdateTimestamp`; `public_id` инициализируется
в `@PrePersist` (`UUID.randomUUID()`), БД-дефолт остаётся для вставок в обход JPA.
Так сущность не отправляет `NULL` в NOT NULL-колонки (антипаттерн 8). Альтернатива
`@Generated(event = INSERT)` отвергнута: Hibernate пришлось бы читать значение обратно,
это лишний round-trip без выгоды. `created_by`/`changed_by` остаются обычными полями—
их заполняет сервис в отдельном изменении.

**D3. Soft delete—только через `active`.**
Поле остаётся `boolean`, по умолчанию `true`; репозитории отдают только активные записи.
`@SQLDelete` и каскадное удаление не используются: физического удаления в домене нет.

**D4. Связь один-ко-многим без каскадов.**
`Phone` владеет внешним ключом (`@ManyToOne(fetch = LAZY)` + `@JoinColumn(name = "contact_id")`),
`Contact`—`@OneToMany(mappedBy = "contact", fetch = LAZY)` без `cascade` и `orphanRemoval`:
телефоны управляются явно, а каскадное удаление противоречит soft delete.

**D5. `equals`/`hashCode` у сущностей не переопределяются.**
Lombok `@EqualsAndHashCode` на сущностях запрещён: циклические ссылки и изменяемый `id`
ломают коллекции. Сравнение—по идентичности объекта, поиск—по `id`/`public_id`.

**D6. Репозитории—Spring Data JPA с производными запросами.**
`ContactRepository`: `findByPublicIdAndActiveTrue(UUID)`, `findByActiveTrue(Pageable)`.
`PhoneRepository`: `findByContactIdAndActiveTrue(Long)`. Собственный SQL не нужен, пока
нет фильтров видимости.

**D7. Тесты—срез `@DataJpaTest` на профиле `h2`.**
`@AutoConfigureTestDatabase(replace = NONE)` + `@ActiveProfiles("h2")`, Liquibase поднимает
H2-схему из `db/h2`. Сценарии спеки покрываются здесь же; гейт 80% считается по этим тестам.

## Risks / Trade-offs

- **Расхождение H2 и PostgreSQL** (частичный индекс) → инвариант «один основной номер»
  проверяется на PostgreSQL, тесты на H2 его не дублируют.
- **`@UpdateTimestamp` и flush** → значение меняется при изменении сущности; в тесте нужен
  явный `flush`, иначе `updated_at` не пересчитается.
- **Пропуски в id** из-за блока 100 → нормальное поведение, тест не должен ждать +1.
- **Lombok и покрытие** → геттеры/сеттеры фильтруются JaCoCo (`@lombok.Generated`);
  если фильтр не сработает, классы придётся исключить осознанно.
- **Две точки генерации `public_id`** (код и БД) → обе дают UUID; расхождение возможно
  только для прямых SQL-вставок, для JPA источник один—код.

## Migration Plan

1. Добавить сущности и репозитории.
2. Добавить тесты персистентности.
3. Прогнать `SPRING_PROFILES_ACTIVE=h2 ./mvnw verify`.
Откат—удалить новые файлы; схема и миграции не меняются.

## Open Questions

Владелец и видимость контакта не выражены в схеме (TODO в `01-product-context.md`
и `03-architecture.md`). На маппинг текущих полей не влияет.
