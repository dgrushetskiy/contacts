package ru.gothmog.ws.contacts.repository;

import jakarta.persistence.EntityManager;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;
import ru.gothmog.ws.contacts.model.entity.Contact;
import ru.gothmog.ws.contacts.model.entity.Phone;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertThrows;

@SpringBootTest(properties = "spring.liquibase.enabled=true")
@ActiveProfiles("h2")
@Transactional
class ContactPersistenceTest {

    @Autowired
    private ContactRepository contactRepository;

    @Autowired
    private PhoneRepository phoneRepository;

    @Autowired
    private EntityManager entityManager;

    @Test
    void savesContactWithGeneratedIdPublicIdAndAudit() {
        Contact contact = contact("Ivan", "Petrov");

        contactRepository.saveAndFlush(contact);

        assertThat(contact.getId()).isNotNull();
        assertThat(contact.getPublicId()).isNotNull();
        assertThat(contact.getCreatedAt()).isNotNull();
        assertThat(contact.getUpdatedAt()).isNotNull();
    }

    @Test
    void updatesTimestampOnChange() throws InterruptedException {
        Contact contact = contact("Ivan", "Petrov");
        contactRepository.saveAndFlush(contact);
        var createdAt = contact.getCreatedAt();
        var updatedAt = contact.getUpdatedAt();

        Thread.sleep(10);
        contact.setFirstName("Petr");
        contactRepository.saveAndFlush(contact);

        assertThat(contact.getUpdatedAt()).isAfter(updatedAt);
        assertThat(contact.getCreatedAt()).isEqualTo(createdAt);
    }

    @Test
    void storesPhonesOfContact() {
        Contact contact = contact("Ivan", "Petrov");
        contactRepository.saveAndFlush(contact);
        phoneRepository.saveAndFlush(phone(contact, "+79161234567", true));
        phoneRepository.saveAndFlush(phone(contact, "+79161234568", false));
        entityManager.clear();

        Contact reloaded = contactRepository.findById(contact.getId()).orElseThrow();

        assertThat(reloaded.getPhones()).hasSize(2);
        assertThat(phoneRepository.findByContactIdAndActiveTrue(contact.getId())).hasSize(2);
    }

    @Test
    void assignsAuditAndPublicIdToPhone() {
        Contact contact = contact("Ivan", "Petrov");
        contactRepository.saveAndFlush(contact);

        Phone phone = phoneRepository.saveAndFlush(phone(contact, "+79161234567", true));

        assertThat(phone.getPublicId()).isNotNull();
        assertThat(phone.getCreatedAt()).isNotNull();
        assertThat(phone.getUpdatedAt()).isNotNull();
    }

    @Test
    void rejectsPhoneForUnknownContact() {
        Phone phone = new Phone();
        phone.setPhone("+79161234567");
        phone.setContact(entityManager.getReference(Contact.class, 999_999L));

        assertThrows(DataIntegrityViolationException.class, () -> phoneRepository.saveAndFlush(phone));
    }

    @Test
    void hidesDeactivatedContactFromActiveQueries() {
        Contact contact = contact("Ivan", "Petrov");
        contactRepository.saveAndFlush(contact);
        var publicId = contact.getPublicId();

        contact.setActive(false);
        contactRepository.saveAndFlush(contact);

        assertThat(contactRepository.findByPublicIdAndActiveTrue(publicId)).isEmpty();
        assertThat(contactRepository.findById(contact.getId())).isPresent();
    }

    @Test
    void pagesActiveContacts() {
        contactRepository.saveAndFlush(contact("A", "One"));
        contactRepository.saveAndFlush(contact("B", "Two"));
        contactRepository.saveAndFlush(contact("C", "Three"));

        Page<Contact> page = contactRepository.findByActiveTrue(PageRequest.of(0, 2));

        assertThat(page.getContent()).hasSize(2);
        assertThat(page.getTotalElements()).isEqualTo(3);
    }

    @Test
    void rejectsDuplicatePhoneWithinContact() {
        Contact contact = contact("Ivan", "Petrov");
        contactRepository.saveAndFlush(contact);
        phoneRepository.saveAndFlush(phone(contact, "+79161234567", false));

        assertThrows(DataIntegrityViolationException.class,
                () -> phoneRepository.saveAndFlush(phone(contact, "+79161234567", false)));
    }

    @Test
    void rejectsDuplicatePublicId() {
        Contact first = contact("Ivan", "Petrov");
        contactRepository.saveAndFlush(first);
        Contact second = contact("Petr", "Ivanov");
        second.setPublicId(first.getPublicId());

        assertThrows(DataIntegrityViolationException.class,
                () -> contactRepository.saveAndFlush(second));
    }

    private Contact contact(String firstName, String lastName) {
        Contact contact = new Contact();
        contact.setFirstName(firstName);
        contact.setLastName(lastName);
        return contact;
    }

    private Phone phone(Contact contact, String number, boolean primary) {
        Phone phone = new Phone();
        phone.setContact(contact);
        phone.setPhone(number);
        phone.setPrimary(primary);
        return phone;
    }
}
