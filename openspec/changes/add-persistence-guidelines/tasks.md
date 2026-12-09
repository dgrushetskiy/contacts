# Tasks

## 1. Документ

- [x] 1.1 Создать `docs/persistence-choices.md` с разделами: коллекции в JPA (`List`/bag
  против `Set`, O-большое, порядок), `equals`/`hashCode` у сущностей, стратегии загрузки
  (`LAZY`/`EAGER`, N+1), связи и каскады, таблица решений.
  Проверка: файл существует, разделы на месте, примеры соответствуют текущему коду
  (`Contact.phones`, `Phone`, `BaseEntity`).
- [x] 1.2 Сверить примеры и выводы с кодом (`model/entity`, `repository`) и стандартами
  `04-engineering-standards.md` и `07-anti-patterns.md`.
  Проверка: нет ссылок на несуществующие классы и поля, нет противоречий со стандартами;
  спорное вынесено в вопросы, а не выдано за решение.

## Примечание к проверкам

- Сверены фактические сигнатуры: `Contact.phones`—`List<Phone>` с `LAZY`,
  `Phone.contact`—`@ManyToOne(LAZY, optional = false)` + `@JoinColumn(contact_id)`,
  методы репозиториев `findByPublicIdAndActiveTrue`, `findByActiveTrue(Pageable)`,
  `findByContactIdAndActiveTrue`.
- `open-in-view: false` подтверждён в обоих профилях; `jdbc.batch_size: 100`—в профиле
  PostgreSQL; правило «`batch_size` = `allocationSize` = `INCREMENT BY`» взято из
  `04-engineering-standards.md`.
- Ловушка с `DEFAULT NOW()`/`gen_random_uuid()` взята из `07-anti-patterns.md`.
