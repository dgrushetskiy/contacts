package ru.gothmog.ws.contacts.model.entity;

import jakarta.persistence.Column;
import jakarta.persistence.MappedSuperclass;
import jakarta.persistence.PrePersist;
import lombok.Getter;
import lombok.Setter;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.OffsetDateTime;
import java.util.UUID;

@Getter
@Setter
@MappedSuperclass
public abstract class BaseEntity {

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;

    @Column(name = "created_by", length = 100)
    private String createdBy;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;

    @Column(name = "changed_by", length = 100)
    private String changedBy;

    @Column(name = "active", nullable = false)
    private boolean active = true;

    @Column(name = "public_id", nullable = false, updatable = false)
    private UUID publicId;

    @PrePersist
    void initializePublicId() {
        if (publicId == null) {
            publicId = UUID.randomUUID();
        }
    }
}
