module backend::backend {
    use std::string::{Self, String};
    use sui::object::{UID, ID};
    use sui::tx_context::TxContext;
    use sui::event;
    use sui::table::{Self, Table};
    use sui::clock::{Self, Clock};
    use sui::display;
    use sui::package;

    // ===== Errors =====
    const ENotAuthorized: u64 = 0;
    const EInvalidBloodType: u64 = 1;
    const ERecordNotFound: u64 = 2;
    const ENotDoctor: u64 = 4;
    const EAccessDenied: u64 = 5;

    // ===== Structs =====

    /// One-Time-Witness untuk package initialization
    public struct BACKEND has drop {}

    /// Health ID Card NFT untuk pasien
    public struct HealthCard has key, store {
        id: UID,
        name: String,
        date_of_birth: String,
        blood_type: String,
        bpjs_number: String,
        wallet_address: address,
        qr_code_url: String,
        created_at: u64,
    }

    /// Doctor Badge NFT untuk verifikasi dokter
    public struct DoctorBadge has key, store {
        id: UID,
        doctor_name: String,
        specialization: String,
        str_number: String, // STR ID
        verified: bool,
        created_at: u64,
    }

    /// Medical Record Registry
    public struct MedicalRecord has key, store {
        id: UID,
        patient_id: ID, // Health Card ID
        record_type: String, // "Lab Result", "Prescription", "X-Ray", etc
        ipfs_hash: String,
        diagnosis: String,
        medication: String,
        is_private: bool,
        created_at: u64,
    }

    /// Global registry untuk access control
    public struct HealthRegistry has key {
        id: UID,
        // patient_address -> doctor_address -> granted
        access_permissions: Table<address, Table<address, bool>>,
        // health card id -> patient address
        health_cards: Table<ID, address>,
        // doctor address -> doctor badge id (simplified)
        doctor_addresses: Table<address, bool>,
        // menyimpan semua medical records untuk query
        all_medical_records: Table<ID, MedicalRecord>,
        // patient address -> vector of record IDs
        patient_records: Table<address, vector<ID>>,
        admin: address,
    }

    // ===== Events =====

    public struct HealthCardMinted has copy, drop {
        card_id: ID,
        patient: address,
        name: String,
    }

    public struct DoctorBadgeIssued has copy, drop {
        badge_id: ID,
        doctor: address,
        doctor_name: String,
    }

    public struct MedicalRecordAdded has copy, drop {
        record_id: ID,
        patient: address,
        record_type: String,
    }

    public struct AccessGranted has copy, drop {
        patient: address,
        doctor: address,
    }

    public struct AccessRevoked has copy, drop {
        patient: address,
        doctor: address,
    }

    // ===== Initialize Functions =====

    /// Package initialization
    fun init(otw: BACKEND, ctx: &mut TxContext) {
        // Create package
        let keys = vector[
            string::utf8(b"name"),
            string::utf8(b"description"),
            string::utf8(b"image_url"),
            string::utf8(b"creator"),
        ];

        let values = vector[
            string::utf8(b"{name}"),
            string::utf8(b"Decentralized Health Identity System"),
            string::utf8(b"{qr_code_url}"),
            string::utf8(b"Healthcare DApp"),
        ];

        let publisher = package::claim(otw, ctx);
        let mut health_card_display = display::new_with_fields<HealthCard>(
            &publisher, keys, values, ctx
        );
        display::update_version(&mut health_card_display);

        let doctor_values = vector[
            string::utf8(b"{doctor_name} - {specialization}"),
            string::utf8(b"Verified Doctor Credential"),
            string::utf8(b"https://healthcare-dapp.com/doctor-badge.png"),
            string::utf8(b"Healthcare DApp"),
        ];

        let mut doctor_display = display::new_with_fields<DoctorBadge>(
            &publisher, keys, doctor_values, ctx
        );
        display::update_version(&mut doctor_display);

        sui::transfer::public_transfer(health_card_display, tx_context::sender(ctx));
        sui::transfer::public_transfer(doctor_display, tx_context::sender(ctx));
        sui::transfer::public_transfer(publisher, tx_context::sender(ctx));

        // Create global registry
        let registry = HealthRegistry {
            id: object::new(ctx),
            access_permissions: table::new(ctx),
            health_cards: table::new(ctx),
            doctor_addresses: table::new(ctx),
            all_medical_records: table::new(ctx),
            patient_records: table::new(ctx),
            admin: tx_context::sender(ctx),
        };

        sui::transfer::share_object(registry);
    }

    // ===== Patient Functions =====

    /// Mint Health Card NFT untuk pasien baru
    public entry fun mint_health_card(
        registry: &mut HealthRegistry,
        name: String,
        date_of_birth: String,
        blood_type: String,
        bpjs_number: String,
        qr_code_url: String,
        clock: &Clock,
        ctx: &mut TxContext
    ) {
        // Validate blood type
        assert!(is_valid_blood_type(&blood_type), EInvalidBloodType);

        let sender = tx_context::sender(ctx);
        let card_id = object::new(ctx);
        let card_id_copy = object::uid_to_inner(&card_id);

        let health_card = HealthCard {
            id: card_id,
            name,
            date_of_birth,
            blood_type,
            bpjs_number,
            wallet_address: sender,
            qr_code_url,
            created_at: clock::timestamp_ms(clock),
        };

        // Register health card
        table::add(&mut registry.health_cards, card_id_copy, sender);
        
        // Add empty permission table untuk patient
        if (!table::contains(&registry.access_permissions, sender)) {
            table::add(&mut registry.access_permissions, sender, table::new(ctx));
        };

        // Initialize empty records vector for patient
        if (!table::contains(&registry.patient_records, sender)) {
            table::add(&mut registry.patient_records, sender, std::vector::empty<ID>());
        };

        event::emit(HealthCardMinted {
            card_id: card_id_copy,
            patient: sender,
            name: health_card.name,
        });

        sui::transfer::public_transfer(health_card, sender);
    }

    /// Upload medical record
    public entry fun add_medical_record(
        registry: &mut HealthRegistry,
        health_card: &HealthCard,
        record_type: String,
        ipfs_hash: String,
        diagnosis: String,
        medication: String,
        is_private: bool,
        clock: &Clock,
        ctx: &mut TxContext
    ) {
        let sender = tx_context::sender(ctx);
        assert!(health_card.wallet_address == sender, ENotAuthorized);

        let record_id = object::new(ctx);
        let record_id_copy = object::uid_to_inner(&record_id);
        let record_type_copy = record_type; // Copy for event

        let medical_record = MedicalRecord {
            id: record_id,
            patient_id: object::uid_to_inner(&health_card.id),
            record_type: record_type_copy,
            ipfs_hash,
            diagnosis,
            medication,
            is_private,
            created_at: clock::timestamp_ms(clock),
        };

        // Store record in registry
        table::add(&mut registry.all_medical_records, record_id_copy, medical_record);

        // Add to patient's records
        if (!table::contains(&registry.patient_records, sender)) {
            table::add(&mut registry.patient_records, sender, std::vector::empty<ID>());
        };
        let patient_record_list = table::borrow_mut(&mut registry.patient_records, sender);
        std::vector::push_back(patient_record_list, record_id_copy);

        event::emit(MedicalRecordAdded {
            record_id: record_id_copy,
            patient: sender,
            record_type: record_type_copy,
        });
    }

    /// Grant access untuk dokter
    public entry fun grant_doctor_access(
        registry: &mut HealthRegistry,
        doctor_address: address,
        ctx: &mut TxContext
    ) {
        let patient = tx_context::sender(ctx);
        
        // Pastikan doctor punya badge
        let has_doctor_badge = has_doctor_badge_for_address(registry, doctor_address);
        assert!(has_doctor_badge, ENotDoctor);

        if (!table::contains(&registry.access_permissions, patient)) {
            table::add(&mut registry.access_permissions, patient, table::new(ctx));
        };

        let patient_permissions = table::borrow_mut(&mut registry.access_permissions, patient);
        
        if (table::contains(patient_permissions, doctor_address)) {
            *table::borrow_mut(patient_permissions, doctor_address) = true;
        } else {
            table::add(patient_permissions, doctor_address, true);
        };

        event::emit(AccessGranted {
            patient,
            doctor: doctor_address,
        });
    }

    /// Revoke access dari dokter
    public entry fun revoke_doctor_access(
        registry: &mut HealthRegistry,
        doctor_address: address,
        ctx: &mut TxContext
    ) {
        let patient = tx_context::sender(ctx);
        assert!(table::contains(&registry.access_permissions, patient), EAccessDenied);

        let patient_permissions = table::borrow_mut(&mut registry.access_permissions, patient);
        if (table::contains(patient_permissions, doctor_address)) {
            *table::borrow_mut(patient_permissions, doctor_address) = false;
        };

        event::emit(AccessRevoked {
            patient,
            doctor: doctor_address,
        });
    }

    // ===== Doctor Functions =====

    /// Issue doctor badge (hanya admin yang bisa)
    public entry fun issue_doctor_badge(
        registry: &mut HealthRegistry,
        doctor_address: address,
        doctor_name: String,
        specialization: String,
        str_number: String,
        clock: &Clock,
        ctx: &mut TxContext
    ) {
        assert!(tx_context::sender(ctx) == registry.admin, ENotAuthorized);

        let badge_id = object::new(ctx);
        let badge_id_copy = object::uid_to_inner(&badge_id);

        let doctor_badge = DoctorBadge {
            id: badge_id,
            doctor_name,
            specialization,
            str_number,
            verified: true,
            created_at: clock::timestamp_ms(clock),
        };

        // Register doctor address
        if (!table::contains(&registry.doctor_addresses, doctor_address)) {
            table::add(&mut registry.doctor_addresses, doctor_address, true);
        };

        event::emit(DoctorBadgeIssued {
            badge_id: badge_id_copy,
            doctor: doctor_address,
            doctor_name: doctor_badge.doctor_name,
        });

        sui::transfer::public_transfer(doctor_badge, doctor_address);
    }

    // ===== View Functions =====

    /// Get all medical records untuk seorang pasien
    public fun get_all_medical_records_for_patient(
        registry: &HealthRegistry,
        patient_address: address
    ): vector<ID> {
        if (!table::contains(&registry.patient_records, patient_address)) {
            return std::vector::empty<ID>()
        };
        *table::borrow(&registry.patient_records, patient_address)
    }

    /// Get medical record by ID
    public fun get_medical_record_by_id(
        registry: &HealthRegistry,
        record_id: ID
    ): (String, String, String, String, bool, u64) {
        assert!(table::contains(&registry.all_medical_records, record_id), ERecordNotFound);
        let record = table::borrow(&registry.all_medical_records, record_id);
        (
            record.record_type,
            record.ipfs_hash,
            record.diagnosis,
            record.medication,
            record.is_private,
            record.created_at
        )
    }

    /// Get patient address by health card ID
    public fun get_patient_by_health_card(
        registry: &HealthRegistry,
        card_id: ID
    ): address {
        assert!(table::contains(&registry.health_cards, card_id), ERecordNotFound);
        *table::borrow(&registry.health_cards, card_id)
    }

    /// Check apakah dokter punya akses ke data pasien
    public fun has_doctor_access(
        registry: &HealthRegistry,
        patient_address: address,
        doctor_address: address
    ): bool {
        if (!table::contains(&registry.access_permissions, patient_address)) {
            return false
        };

        let patient_permissions = table::borrow(&registry.access_permissions, patient_address);
        if (!table::contains(patient_permissions, doctor_address)) {
            return false
        };

        *table::borrow(patient_permissions, doctor_address)
    }

    /// Check apakah address punya doctor badge (simplified version)
    public fun has_doctor_badge_for_address(
        registry: &HealthRegistry,
        doctor_address: address
    ): bool {
        table::contains(&registry.doctor_addresses, doctor_address)
    }

    /// Get health card info (public data only)
    public fun get_health_card_public_info(health_card: &HealthCard): (String, String, String) {
        (health_card.name, health_card.date_of_birth, health_card.blood_type)
    }

    /// Get complete health card info
    public fun get_health_card_full_info(health_card: &HealthCard): (String, String, String, String, address, String, u64) {
        (
            health_card.name,
            health_card.date_of_birth,
            health_card.blood_type,
            health_card.bpjs_number,
            health_card.wallet_address,
            health_card.qr_code_url,
            health_card.created_at
        )
    }

    /// Get doctor badge info
    public fun get_doctor_badge_info(badge: &DoctorBadge): (String, String, String, bool, u64) {
        (
            badge.doctor_name,
            badge.specialization,
            badge.str_number,
            badge.verified,
            badge.created_at
        )
    }

    /// Get medical record info (butuh permission check di frontend)
    public fun get_medical_record_info(record: &MedicalRecord): (String, String, String, String, bool) {
        (record.record_type, record.ipfs_hash, record.diagnosis, record.medication, record.is_private)
    }

    // ===== Helper Functions =====

   fun is_valid_blood_type(blood_type: &String): bool {
    let valid_types = vector[
        string::utf8(b"A"), 
        string::utf8(b"B"), 
        string::utf8(b"AB"), 
        string::utf8(b"O"),
    ];
    std::vector::contains(&valid_types, blood_type)
}


    // ===== Test Functions =====
    #[test_only]
    public fun init_for_testing(ctx: &mut TxContext) {
        init(BACKEND {}, ctx);
    }
}