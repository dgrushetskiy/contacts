# Tasks

## 1. Сущности

- [x] 1.1 Создать `Contact` в `model/entity`: поля по таблице `contacts`, `@SequenceGenerator`
  с `allocationSize = 100`, `@CreationTimestamp`/`@UpdateTimestamp`, инициализация `public_id`
  в `@PrePersist`.
  Проверка: тест сохраняет контакт; id присвоен из последовательности, `created_at` и `public_id`
  заполнены, при обновлении меняется `updated_at`.
- [x] 1.2 Создать `Phone` с `@ManyToOne` на `Contact` и обратную `@OneToMany` без каскадов
  и `orphanRemoval`.
  Проверка: тест сохраняет контакт с двумя телефонами и читает их; телефон с несуществующим
  `contact_id` отклоняется нарушением внешнего ключа.

## 2. Soft delete и репозитории

- [x] 2.1 Добавить `active` с дефолтом `true` и выборки только активных записей.
  Проверка: после снятия признака `findByPublicIdAndActiveTrue` пуст, запись остаётся
  в хранилище.
- [x] 2.2 Создать `ContactRepository` и `PhoneRepository` с методами
  `findByPublicIdAndActiveTrue`, `findByActiveTrue(Pageable)`, `findByContactIdAndActiveTrue`.
  Проверка: тесты репозиториев зелёные.

## 3. Ограничения и сборка

- [x] 3.1 Тесты уникальности: повтор `(contact_id, phone)` и повтор `public_id` дают
  `DataIntegrityViolationException`.
  Проверка: тесты зелёные.
- [x] 3.2 Прогнать `SPRING_PROFILES_ACTIVE=h2 ./mvnw verify`.
  Проверка: сборка зелёная, покрытие строк ≥ 80%, отчёт построен.

## Примечание к проверкам

- `SPRING_PROFILES_ACTIVE=h2 ./mvnw verify` — 9 тестов зелёные, `All coverage checks have been met`.
- Дополнительно контекст поднят на профиле `postgresql` с `ddl-auto: validate`: Hibernate
  не нашёл расхождений между сущностями и схемой (`Started ContactsApplication`).
- Частичный индекс основного номера на H2 отсутствует, поэтому инвариант «один основной»
  остаётся проверяемым только на PostgreSQL (как и в `add-contact-phones`).
