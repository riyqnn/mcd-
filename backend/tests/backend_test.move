#[test_only]
module backend::backend_test {
    use backend::backend::{
        Self,
        HealthRegistry,
        HealthCard,
        DoctorBadge
    };
    use sui::test_scenario::{Self, Scenario};
    use sui::clock::{Self, Clock};
    use sui::object::{Self, ID};
    use std::string;
    use std::vector;

    // Test addresses
    const ADMIN: address = @0xA;
    const PATIENT1: address = @0xB;
    const PATIENT2: address = @0xC;
    const DOCTOR1: address = @0xD;
    const UNAUTHORIZED: address = @0xF;

    // Helper function to create test scenario
    fun create_test_scenario(): Scenario {
        test_scenario::begin(ADMIN)
    }

    // Helper function to setup basic test environment
    fun setup_test_environment(scenario: &mut Scenario): ID {
        test_scenario::next_tx(scenario, ADMIN);
        {
            backend::init_for_testing(test_scenario::ctx(scenario));
        };

        test_scenario::next_tx(scenario, ADMIN);
        let registry_id = {
            let registry = test_scenario::take_shared<HealthRegistry>(scenario);
            let id = object::id(&registry);
            test_scenario::return_shared(registry);
            id
        };
        registry_id
    }

    // Helper function to create clock
    fun create_test_clock(scenario: &mut Scenario): Clock {
        test_scenario::next_tx(scenario, ADMIN);
        clock::create_for_testing(test_scenario::ctx(scenario))
    }

    #[test]
    fun test_init_success() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);

        test_scenario::next_tx(&mut scenario, ADMIN);
        {
            let registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            // Registry should be created successfully
            assert!(object::id(&registry) != object::id_from_address(@0x0), 0);
            test_scenario::return_shared(registry);
        };

        test_scenario::end(scenario);
    }

    #[test]
    fun test_mint_health_card_success() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::mint_health_card(
                &mut registry,
                string::utf8(b"John Doe"),
                string::utf8(b"1990-01-01"),
                string::utf8(b"A"),
                string::utf8(b"123456789"),
                string::utf8(b"https://example.com/qr"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let health_card = test_scenario::take_from_sender<HealthCard>(&scenario);
            let (name, dob, blood_type) = backend::get_health_card_public_info(&health_card);
            
            assert!(name == string::utf8(b"John Doe"), 1);
            assert!(dob == string::utf8(b"1990-01-01"), 2);
            assert!(blood_type == string::utf8(b"A"), 3);

            test_scenario::return_to_sender(&scenario, health_card);
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = 1)]
    fun test_mint_health_card_invalid_blood_type() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::mint_health_card(
                &mut registry,
                string::utf8(b"John Doe"),
                string::utf8(b"1990-01-01"),
                string::utf8(b"Z"), // Invalid blood type
                string::utf8(b"123456789"),
                string::utf8(b"https://example.com/qr"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }

    #[test]
    fun test_issue_doctor_badge_success() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        test_scenario::next_tx(&mut scenario, ADMIN);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::issue_doctor_badge(
                &mut registry,
                DOCTOR1,
                string::utf8(b"Dr. Smith"),
                string::utf8(b"Cardiologist"),
                string::utf8(b"STR123456"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        test_scenario::next_tx(&mut scenario, DOCTOR1);
        {
            let doctor_badge = test_scenario::take_from_address<DoctorBadge>(&scenario, DOCTOR1);
            let (name, specialization, str_number, verified, _) = backend::get_doctor_badge_info(&doctor_badge);
            
            assert!(name == string::utf8(b"Dr. Smith"), 4);
            assert!(specialization == string::utf8(b"Cardiologist"), 5);
            assert!(str_number == string::utf8(b"STR123456"), 6);
            assert!(verified == true, 7);

            test_scenario::return_to_address(DOCTOR1, doctor_badge);
        };

        test_scenario::next_tx(&mut scenario, ADMIN);
        {
            let registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            assert!(backend::has_doctor_badge_for_address(&registry, DOCTOR1), 8);
            test_scenario::return_shared(registry);
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = 0)]
    fun test_issue_doctor_badge_unauthorized() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        test_scenario::next_tx(&mut scenario, UNAUTHORIZED); // Not admin
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::issue_doctor_badge(
                &mut registry,
                DOCTOR1,
                string::utf8(b"Dr. Smith"),
                string::utf8(b"Cardiologist"),
                string::utf8(b"STR123456"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }

    #[test]
    fun test_add_medical_record_success() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        // First mint a health card
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::mint_health_card(
                &mut registry,
                string::utf8(b"John Doe"),
                string::utf8(b"1990-01-01"),
                string::utf8(b"A"),
                string::utf8(b"123456789"),
                string::utf8(b"https://example.com/qr"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        // Then add medical record
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let health_card = test_scenario::take_from_sender<HealthCard>(&scenario);
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::add_medical_record(
                &mut registry,
                &health_card,
                string::utf8(b"Lab Result"),
                string::utf8(b"QmTestHash123"),
                string::utf8(b"Normal blood work"),
                string::utf8(b"None"),
                false,
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_to_sender(&scenario, health_card);
            test_scenario::return_shared(registry);
        };

        // Check if record was added
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            let records = backend::get_all_medical_records_for_patient(&registry, PATIENT1);
            assert!(vector::length(&records) == 1, 9);
            test_scenario::return_shared(registry);
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }

    #[test]
    fun test_grant_and_revoke_doctor_access() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        // Issue doctor badge first
        test_scenario::next_tx(&mut scenario, ADMIN);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::issue_doctor_badge(
                &mut registry,
                DOCTOR1,
                string::utf8(b"Dr. Smith"),
                string::utf8(b"Cardiologist"),
                string::utf8(b"STR123456"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        // Grant access from patient
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::grant_doctor_access(
                &mut registry,
                DOCTOR1,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        // Check access granted
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            assert!(backend::has_doctor_access(&registry, PATIENT1, DOCTOR1), 10);
            test_scenario::return_shared(registry);
        };

        // Revoke access
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::revoke_doctor_access(
                &mut registry,
                DOCTOR1,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        // Check access revoked
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            assert!(!backend::has_doctor_access(&registry, PATIENT1, DOCTOR1), 11);
            test_scenario::return_shared(registry);
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = 4)]
    fun test_grant_access_to_non_doctor() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);

        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            // Try to grant access to someone without doctor badge
            backend::grant_doctor_access(
                &mut registry,
                UNAUTHORIZED,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        test_scenario::end(scenario);
    }

    #[test]
    fun test_get_medical_record_by_id() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        // Setup: mint health card and add record
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::mint_health_card(
                &mut registry,
                string::utf8(b"John Doe"),
                string::utf8(b"1990-01-01"),
                string::utf8(b"A"),
                string::utf8(b"123456789"),
                string::utf8(b"https://example.com/qr"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let health_card = test_scenario::take_from_sender<HealthCard>(&scenario);
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::add_medical_record(
                &mut registry,
                &health_card,
                string::utf8(b"Lab Result"),
                string::utf8(b"QmTestHash123"),
                string::utf8(b"Normal blood work"),
                string::utf8(b"Vitamin D"),
                false,
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_to_sender(&scenario, health_card);
            test_scenario::return_shared(registry);
        };

        // Test getting record by ID
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            let records = backend::get_all_medical_records_for_patient(&registry, PATIENT1);
            
            if (vector::length(&records) > 0) {
                let record_id = *vector::borrow(&records, 0);
                let (record_type, ipfs_hash, diagnosis, medication, is_private, _) = 
                    backend::get_medical_record_by_id(&registry, record_id);
                
                assert!(record_type == string::utf8(b"Lab Result"), 12);
                assert!(ipfs_hash == string::utf8(b"QmTestHash123"), 13);
                assert!(diagnosis == string::utf8(b"Normal blood work"), 14);
                assert!(medication == string::utf8(b"Vitamin D"), 15);
                assert!(is_private == false, 16);
            };

            test_scenario::return_shared(registry);
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }

    #[test]
    fun test_all_blood_types() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        let blood_types = vector[
            string::utf8(b"A"),
            string::utf8(b"B"),
            string::utf8(b"AB"),
            string::utf8(b"O"),
        ];

        let mut i = 0;
        while (i < vector::length(&blood_types)) {
            let blood_type = *vector::borrow(&blood_types, i);
            
            test_scenario::next_tx(&mut scenario, PATIENT1);
            {
                let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
                
                backend::mint_health_card(
                    &mut registry,
                    string::utf8(b"Test Patient"),
                    string::utf8(b"1990-01-01"),
                    blood_type,
                    string::utf8(b"123456789"),
                    string::utf8(b"https://example.com/qr"),
                    &clock,
                    test_scenario::ctx(&mut scenario)
                );

                test_scenario::return_shared(registry);
            };

            // Clean up for next iteration
            test_scenario::next_tx(&mut scenario, PATIENT1);
            {
                let health_card = test_scenario::take_from_sender<HealthCard>(&scenario);
                test_scenario::return_to_sender(&scenario, health_card);
            };

            i = i + 1;
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }

    #[test]
    fun test_health_card_full_info() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::mint_health_card(
                &mut registry,
                string::utf8(b"John Doe"),
                string::utf8(b"1990-01-01"),
                string::utf8(b"A"),
                string::utf8(b"123456789"),
                string::utf8(b"https://example.com/qr"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let health_card = test_scenario::take_from_sender<HealthCard>(&scenario);
            let (name, dob, blood_type, bpjs, wallet, qr, _) = backend::get_health_card_full_info(&health_card);
            
            assert!(name == string::utf8(b"John Doe"), 17);
            assert!(dob == string::utf8(b"1990-01-01"), 18);
            assert!(blood_type == string::utf8(b"A"), 19);
            assert!(bpjs == string::utf8(b"123456789"), 20);
            assert!(wallet == PATIENT1, 21);
            assert!(qr == string::utf8(b"https://example.com/qr"), 22);

            test_scenario::return_to_sender(&scenario, health_card);
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }

    #[test]
    fun test_multiple_patients_and_records() {
        let mut scenario = create_test_scenario();
        setup_test_environment(&mut scenario);
        let clock = create_test_clock(&mut scenario);

        // Create health cards for two patients
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::mint_health_card(
                &mut registry,
                string::utf8(b"John Doe"),
                string::utf8(b"1990-01-01"),
                string::utf8(b"A"),
                string::utf8(b"123456789"),
                string::utf8(b"https://example.com/qr1"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        test_scenario::next_tx(&mut scenario, PATIENT2);
        {
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::mint_health_card(
                &mut registry,
                string::utf8(b"Jane Smith"),
                string::utf8(b"1985-05-15"),
                string::utf8(b"B"),
                string::utf8(b"987654321"),
                string::utf8(b"https://example.com/qr2"),
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_shared(registry);
        };

        // Add records for both patients
        test_scenario::next_tx(&mut scenario, PATIENT1);
        {
            let health_card = test_scenario::take_from_sender<HealthCard>(&scenario);
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::add_medical_record(
                &mut registry,
                &health_card,
                string::utf8(b"X-Ray"),
                string::utf8(b"QmXRayHash"),
                string::utf8(b"Chest clear"),
                string::utf8(b"None"),
                true, // private
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_to_sender(&scenario, health_card);
            test_scenario::return_shared(registry);
        };

        test_scenario::next_tx(&mut scenario, PATIENT2);
        {
            let health_card = test_scenario::take_from_sender<HealthCard>(&scenario);
            let mut registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            backend::add_medical_record(
                &mut registry,
                &health_card,
                string::utf8(b"Blood Test"),
                string::utf8(b"QmBloodHash"),
                string::utf8(b"High cholesterol"),
                string::utf8(b"Statins"),
                false,
                &clock,
                test_scenario::ctx(&mut scenario)
            );

            test_scenario::return_to_sender(&scenario, health_card);
            test_scenario::return_shared(registry);
        };

        // Check both patients have their own records
        test_scenario::next_tx(&mut scenario, ADMIN);
        {
            let registry = test_scenario::take_shared<HealthRegistry>(&scenario);
            
            let records1 = backend::get_all_medical_records_for_patient(&registry, PATIENT1);
            let records2 = backend::get_all_medical_records_for_patient(&registry, PATIENT2);
            
            assert!(vector::length(&records1) == 1, 23);
            assert!(vector::length(&records2) == 1, 24);

            test_scenario::return_shared(registry);
        };

        clock::destroy_for_testing(clock);
        test_scenario::end(scenario);
    }
}