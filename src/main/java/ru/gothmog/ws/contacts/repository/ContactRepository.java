package ru.gothmog.ws.contacts.repository;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import ru.gothmog.ws.contacts.model.entity.Contact;

import java.util.Optional;
import java.util.UUID;

public interface ContactRepository extends JpaRepository<Contact, Long> {

    Optional<Contact> findByPublicIdAndActiveTrue(UUID publicId);

    Page<Contact> findByActiveTrue(Pageable pageable);
}
