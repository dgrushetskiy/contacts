package ru.gothmog.ws.contacts.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import ru.gothmog.ws.contacts.model.entity.Phone;

import java.util.List;

public interface PhoneRepository extends JpaRepository<Phone, Long> {

    List<Phone> findByContactIdAndActiveTrue(Long contactId);
}
