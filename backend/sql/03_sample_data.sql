-- =====================================================================
-- Road Safety Authority (RSA) - Digital Permit & License Management System
-- File    : 03_sample_data.sql
-- Purpose : Realistic sample data (all names are fictional).
-- Notes   : Dates are written relative to CURRENT_DATE so that "expiring soon",
--           "expired" and "overdue" records always exist whenever the script is run.
--           Loaded BEFORE triggers (06) so that history can be inserted freely.
--           Login passwords are  <username>@2026   (e.g. admin / admin@2026)
-- =====================================================================


-- ------------------------------------------------------------------
-- districts
-- ------------------------------------------------------------------
INSERT INTO districts (district_id, name, region) VALUES
  (1, 'Western Area Urban', 'Western Area'),
  (2, 'Western Area Rural', 'Western Area'),
  (3, 'Bombali', 'Northern'),
  (4, 'Falaba', 'Northern'),
  (5, 'Koinadugu', 'Northern'),
  (6, 'Tonkolili', 'Northern'),
  (7, 'Kambia', 'North West'),
  (8, 'Karene', 'North West'),
  (9, 'Port Loko', 'North West'),
  (10, 'Bo', 'Southern'),
  (11, 'Bonthe', 'Southern'),
  (12, 'Moyamba', 'Southern'),
  (13, 'Pujehun', 'Southern'),
  (14, 'Kailahun', 'Eastern'),
  (15, 'Kenema', 'Eastern'),
  (16, 'Kono', 'Eastern');

-- ------------------------------------------------------------------
-- officers (password = username@2026, hashed with SHA-256 'username:password')
-- ------------------------------------------------------------------
INSERT INTO officers (officer_id, badge_number, full_name, role, district_id, phone, email, username, password_hash, hired_date) VALUES
  (1, 'RSA-0001', 'Mohamed Kamara', 'Admin', 1, '+23277100000', 'admin@rsa.gov.sl', 'admin', encode(sha256(convert_to('admin:admin@2026','UTF8')),'hex'), CURRENT_DATE - 1187),
  (2, 'RSA-0002', 'Fatmata Sesay', 'Licensing Clerk', 1, '+23277101111', 'clerk_fatmata@rsa.gov.sl', 'clerk.fatmata', encode(sha256(convert_to('clerk.fatmata:clerk.fatmata@2026','UTF8')),'hex'), CURRENT_DATE - 2008),
  (3, 'RSA-0003', 'Ibrahim Bangura', 'Licensing Clerk', 15, '+23277102222', 'clerk_ibrahim@rsa.gov.sl', 'clerk.ibrahim', encode(sha256(convert_to('clerk.ibrahim:clerk.ibrahim@2026','UTF8')),'hex'), CURRENT_DATE - 2758),
  (4, 'RSA-0004', 'Aminata Conteh', 'Licensing Clerk', 10, '+23277103333', 'clerk_aminata@rsa.gov.sl', 'clerk.aminata', encode(sha256(convert_to('clerk.aminata:clerk.aminata@2026','UTF8')),'hex'), CURRENT_DATE - 2796),
  (5, 'RSA-0005', 'Sorie Turay', 'Examiner', 1, '+23277104444', 'examiner_sorie@rsa.gov.sl', 'examiner.sorie', encode(sha256(convert_to('examiner.sorie:examiner.sorie@2026','UTF8')),'hex'), CURRENT_DATE - 3350),
  (6, 'RSA-0006', 'Hawa Koroma', 'Examiner', 3, '+23277105555', 'examiner_hawa@rsa.gov.sl', 'examiner.hawa', encode(sha256(convert_to('examiner.hawa:examiner.hawa@2026','UTF8')),'hex'), CURRENT_DATE - 1120),
  (7, 'RSA-0007', 'Alusine Jalloh', 'Inspector', 1, '+23277106666', 'inspector_alusine@rsa.gov.sl', 'inspector.alusine', encode(sha256(convert_to('inspector.alusine:inspector.alusine@2026','UTF8')),'hex'), CURRENT_DATE - 1614),
  (8, 'RSA-0008', 'Mariama Kanu', 'Inspector', 9, '+23277107777', 'inspector_mariama@rsa.gov.sl', 'inspector.mariama', encode(sha256(convert_to('inspector.mariama:inspector.mariama@2026','UTF8')),'hex'), CURRENT_DATE - 3161),
  (9, 'RSA-0009', 'Abdul Sankoh', 'Traffic Officer', 1, '+23277108888', 'traffic_abdul@rsa.gov.sl', 'traffic.abdul', encode(sha256(convert_to('traffic.abdul:traffic.abdul@2026','UTF8')),'hex'), CURRENT_DATE - 3245),
  (10, 'RSA-0010', 'Isata Mansaray', 'Traffic Officer', 2, '+23277109999', 'traffic_isata@rsa.gov.sl', 'traffic.isata', encode(sha256(convert_to('traffic.isata:traffic.isata@2026','UTF8')),'hex'), CURRENT_DATE - 2979),
  (11, 'RSA-0011', 'Joseph Lahai', 'Traffic Officer', 14, '+23277111110', 'traffic_joseph@rsa.gov.sl', 'traffic.joseph', encode(sha256(convert_to('traffic.joseph:traffic.joseph@2026','UTF8')),'hex'), CURRENT_DATE - 2422);

-- ------------------------------------------------------------------
-- license_categories
-- ------------------------------------------------------------------
INSERT INTO license_categories (category_id, code, description, min_age, validity_years, fee) VALUES
  (1, 'A', 'Motorcycle / Tricycle', 16, 5, 150),
  (2, 'B', 'Private car / light vehicle', 18, 5, 300),
  (3, 'C', 'Light goods vehicle (pickup, van)', 21, 5, 400),
  (4, 'D', 'Passenger service vehicle (minibus, bus)', 24, 3, 600),
  (5, 'E', 'Heavy goods vehicle (truck, trailer)', 25, 3, 700);

-- ------------------------------------------------------------------
-- vehicle_types
-- ------------------------------------------------------------------
INSERT INTO vehicle_types (type_id, name, description) VALUES
  (1, 'Motorcycle', 'Two-wheeled motor vehicle'),
  (2, 'Tricycle (Keke)', 'Three-wheeled passenger vehicle'),
  (3, 'Saloon Car', 'Private passenger car'),
  (4, 'SUV / 4x4', 'Sport utility vehicle'),
  (5, 'Pickup', 'Light goods vehicle'),
  (6, 'Minibus (Poda-poda)', 'Public passenger minibus'),
  (7, 'Bus', 'Large passenger bus'),
  (8, 'Truck', 'Heavy goods vehicle');

-- ------------------------------------------------------------------
-- permit_types
-- ------------------------------------------------------------------
INSERT INTO permit_types (permit_type_id, name, validity_months, fee) VALUES
  (1, 'Road Worthiness Certificate', 12, 250),
  (2, 'Commercial Operating Permit', 12, 500),
  (3, 'Temporary Movement Permit', 1, 100);

-- ------------------------------------------------------------------
-- violation_types
-- ------------------------------------------------------------------
INSERT INTO violation_types (violation_id, code, description, fine_amount, demerit_points) VALUES
  (1, 'SPD-1', 'Speeding up to 20 km/h over the limit', 300, 2),
  (2, 'SPD-2', 'Speeding more than 20 km/h over the limit', 700, 4),
  (3, 'RLJ', 'Running a red light', 600, 4),
  (4, 'NHM', 'Riding without a helmet', 150, 1),
  (5, 'NSB', 'Not wearing a seatbelt', 150, 1),
  (6, 'DUI', 'Driving under the influence of alcohol', 3000, 12),
  (7, 'PHN', 'Using a mobile phone while driving', 400, 3),
  (8, 'NLC', 'Driving without a valid license', 500, 3),
  (9, 'EXP', 'Vehicle without a valid road-worthiness certificate', 400, 2),
  (10, 'OVL', 'Overloading passengers or goods', 800, 4),
  (11, 'PRK', 'Illegal parking', 100, 0),
  (12, 'DGD', 'Dangerous driving', 1500, 6);

-- ------------------------------------------------------------------
-- drivers (30 fictional citizens)
-- ------------------------------------------------------------------
INSERT INTO drivers (driver_id, national_id, first_name, last_name, date_of_birth, gender, phone, email, address, district_id, registered_on) VALUES
  (1, 'SL-73890916', 'Hassanatu', 'Macauley', CURRENT_DATE - 7525, 'F', '+23276443681', 'hassanatu.macauley1@example.sl', '88 Bo-Kenema Highway', 2, CURRENT_DATE - 1873),
  (2, 'SL-53760716', 'Abdul', 'Conteh', CURRENT_DATE - 6717, 'M', '+23276227268', 'abdul.conteh2@example.sl', '64 Congo Cross', 1, CURRENT_DATE - 2371),
  (3, 'SL-93027895', 'Fatmata', 'Williams', CURRENT_DATE - 7282, 'F', '+23276944039', 'fatmata.williams3@example.sl', '22 Kissy Road', 9, CURRENT_DATE - 2451),
  (4, 'SL-79741374', 'Brima', 'Mansaray', CURRENT_DATE - 6383, 'M', '+23276317040', 'brima.mansaray4@example.sl', '56 Regent Road', 9, CURRENT_DATE - 1407),
  (5, 'SL-71581409', 'Memunatu', 'Cole', CURRENT_DATE - 8569, 'F', '+23276727278', 'memunatu.cole5@example.sl', '30 Goderich Street', 1, CURRENT_DATE - 314),
  (6, 'SL-83464604', 'Hawa', 'Samura', CURRENT_DATE - 10550, 'F', '+23276518546', 'hawa.samura6@example.sl', '5 Lumley Beach Road', 14, CURRENT_DATE - 740),
  (7, 'SL-16071552', 'Fatmata', 'Barrie', CURRENT_DATE - 15566, 'F', '+23276779719', 'fatmata.barrie7@example.sl', '70 Siaka Stevens Street', 10, CURRENT_DATE - 1880),
  (8, 'SL-96013797', 'Brima', 'Macauley', CURRENT_DATE - 19965, 'M', '+23276297687', 'brima.macauley8@example.sl', '62 Magburaka Road', 1, CURRENT_DATE - 113),
  (9, 'SL-27332847', 'Marie', 'Mends', CURRENT_DATE - 18453, 'F', '+23276777015', 'marie.mends9@example.sl', '68 Lumley Beach Road', 16, CURRENT_DATE - 2147),
  (10, 'SL-28484701', 'Nenneh', 'Lahai', CURRENT_DATE - 20320, 'F', '+23276268181', 'nenneh.lahai10@example.sl', '85 Kissy Road', 16, CURRENT_DATE - 1627),
  (11, 'SL-46615522', 'Emmanuel', 'Koroma', CURRENT_DATE - 8390, 'M', '+23276546016', 'emmanuel.koroma11@example.sl', '69 Hill Station', 16, CURRENT_DATE - 352),
  (12, 'SL-61430266', 'Santigie', 'Williams', CURRENT_DATE - 10466, 'M', '+23276419720', 'santigie.williams12@example.sl', '24 Makeni Road', 2, CURRENT_DATE - 745),
  (13, 'SL-45358813', 'Patrick', 'Williams', CURRENT_DATE - 19473, 'M', '+23276586450', 'patrick.williams13@example.sl', '64 Hill Station', 16, CURRENT_DATE - 1208),
  (14, 'SL-72773682', 'Rugiatu', 'Kanu', CURRENT_DATE - 20041, 'F', '+23276285558', 'rugiatu.kanu14@example.sl', '42 Murray Town', 16, CURRENT_DATE - 2004),
  (15, 'SL-69670906', 'Hassanatu', 'Fofanah', CURRENT_DATE - 16893, 'F', '+23276225939', 'hassanatu.fofanah15@example.sl', '68 Murray Town', 3, CURRENT_DATE - 1151),
  (16, 'SL-22692439', 'Fatmata', 'Sesay', CURRENT_DATE - 10920, 'F', '+23276989056', 'fatmata.sesay16@example.sl', '28 Lumley Beach Road', 14, CURRENT_DATE - 50),
  (17, 'SL-22498300', 'Hassanatu', 'Cole', CURRENT_DATE - 18434, 'F', '+23276576172', 'hassanatu.cole17@example.sl', '83 Makeni Road', 2, CURRENT_DATE - 1701),
  (18, 'SL-83156735', 'Memunatu', 'Williams', CURRENT_DATE - 17781, 'F', '+23276921364', 'memunatu.williams18@example.sl', '107 Goderich Street', 15, CURRENT_DATE - 777),
  (19, 'SL-13648678', 'Marie', 'Sesay', CURRENT_DATE - 13667, 'F', '+23276469046', 'marie.sesay19@example.sl', '109 Kissy Road', 15, CURRENT_DATE - 1470),
  (20, 'SL-85430704', 'Patrick', 'Cole', CURRENT_DATE - 13006, 'M', '+23276820536', 'patrick.cole20@example.sl', '74 Murray Town', 1, CURRENT_DATE - 916),
  (21, 'SL-24722812', 'Nenneh', 'Williams', CURRENT_DATE - 8727, 'F', '+23276750939', 'nenneh.williams21@example.sl', '92 Bo-Kenema Highway', 3, CURRENT_DATE - 2306),
  (22, 'SL-86241241', 'Kadiatu', 'Conteh', CURRENT_DATE - 11525, 'F', '+23276866478', 'kadiatu.conteh22@example.sl', '28 Regent Road', 1, CURRENT_DATE - 1237),
  (23, 'SL-85541950', 'Fatmata', 'Bangura', CURRENT_DATE - 8626, 'F', '+23276381123', 'fatmata.bangura23@example.sl', '86 Murray Town', 14, CURRENT_DATE - 573),
  (24, 'SL-23617158', 'Samuel', 'Sankoh', CURRENT_DATE - 9807, 'M', '+23276919504', 'samuel.sankoh24@example.sl', '34 Wilkinson Road', 1, CURRENT_DATE - 1816),
  (25, 'SL-32988153', 'Rugiatu', 'Barrie', CURRENT_DATE - 10222, 'F', '+23276211186', 'rugiatu.barrie25@example.sl', '88 Siaka Stevens Street', 9, CURRENT_DATE - 1489),
  (26, 'SL-34896742', 'Memunatu', 'Koroma', CURRENT_DATE - 19459, 'F', '+23276777321', 'memunatu.koroma26@example.sl', '81 Wilkinson Road', 15, CURRENT_DATE - 2105),
  (27, 'SL-52084090', 'Sulaiman', 'Bangura', CURRENT_DATE - 16767, 'M', '+23276390231', 'sulaiman.bangura27@example.sl', '76 Wilkinson Road', 1, CURRENT_DATE - 1222),
  (28, 'SL-52225137', 'Sulaiman', 'Cole', CURRENT_DATE - 16624, 'M', '+23276269230', 'sulaiman.cole28@example.sl', '34 Bo-Kenema Highway', 1, CURRENT_DATE - 287),
  (29, 'SL-11861671', 'Brima', 'Kamara', CURRENT_DATE - 9324, 'M', '+23276531638', 'brima.kamara29@example.sl', '111 Bo-Kenema Highway', 1, CURRENT_DATE - 1727),
  (30, 'SL-12070978', 'Alpha', 'Barrie', CURRENT_DATE - 9868, 'M', '+23276160095', 'alpha.barrie30@example.sl', '13 Lumley Beach Road', 16, CURRENT_DATE - 124);

-- ------------------------------------------------------------------
-- driving_tests
-- ------------------------------------------------------------------
INSERT INTO driving_tests (test_id, driver_id, category_id, test_type, test_date, score, examiner_id) VALUES
  (1, 5, 2, 'Theory', CURRENT_DATE - 1519, 62, 5),
  (2, 5, 2, 'Practical', CURRENT_DATE - 1531, 90, 6),
  (3, 6, 2, 'Theory', CURRENT_DATE - 920, 84, 5),
  (4, 6, 2, 'Practical', CURRENT_DATE - 939, 80, 6),
  (5, 7, 2, 'Theory', CURRENT_DATE - 2129, 68, 6),
  (6, 7, 2, 'Practical', CURRENT_DATE - 2123, 98, 5),
  (7, 8, 1, 'Theory', CURRENT_DATE - 431, 78, 6),
  (8, 8, 1, 'Practical', CURRENT_DATE - 422, 73, 6),
  (9, 9, 2, 'Theory', CURRENT_DATE - 3011, 82, 5),
  (10, 9, 2, 'Practical', CURRENT_DATE - 3019, 76, 6),
  (11, 10, 3, 'Theory', CURRENT_DATE - 733, 62, 6),
  (12, 10, 3, 'Practical', CURRENT_DATE - 734, 81, 6),
  (13, 11, 2, 'Theory', CURRENT_DATE - 228, 56, 6),
  (14, 11, 2, 'Practical', CURRENT_DATE - 216, 90, 5),
  (15, 12, 4, 'Theory', CURRENT_DATE - 1033, 62, 5),
  (16, 12, 4, 'Practical', CURRENT_DATE - 1029, 62, 5),
  (17, 13, 2, 'Theory', CURRENT_DATE - 1911, 63, 6),
  (18, 13, 2, 'Practical', CURRENT_DATE - 1929, 96, 6),
  (19, 14, 1, 'Theory', CURRENT_DATE - 110, 82, 5),
  (20, 14, 1, 'Practical', CURRENT_DATE - 121, 81, 6),
  (21, 15, 2, 'Theory', CURRENT_DATE - 82, 70, 6),
  (22, 15, 2, 'Practical', CURRENT_DATE - 91, 69, 5),
  (23, 16, 5, 'Theory', CURRENT_DATE - 1315, 89, 5),
  (24, 16, 5, 'Practical', CURRENT_DATE - 1331, 89, 6),
  (25, 17, 2, 'Theory', CURRENT_DATE - 2338, 71, 5),
  (26, 17, 2, 'Practical', CURRENT_DATE - 2317, 56, 5),
  (27, 18, 3, 'Theory', CURRENT_DATE - 518, 89, 6),
  (28, 18, 3, 'Practical', CURRENT_DATE - 523, 71, 6),
  (29, 19, 2, 'Theory', CURRENT_DATE - 1214, 95, 5),
  (30, 19, 2, 'Practical', CURRENT_DATE - 1236, 66, 5),
  (31, 20, 1, 'Theory', CURRENT_DATE - 2030, 87, 6),
  (32, 20, 1, 'Practical', CURRENT_DATE - 2020, 95, 6),
  (33, 21, 2, 'Theory', CURRENT_DATE - 1761, 97, 5),
  (34, 21, 2, 'Practical', CURRENT_DATE - 1780, 70, 6),
  (35, 22, 4, 'Theory', CURRENT_DATE - 811, 69, 5),
  (36, 22, 4, 'Practical', CURRENT_DATE - 839, 80, 6),
  (37, 23, 2, 'Theory', CURRENT_DATE - 1853, 69, 6),
  (38, 23, 2, 'Practical', CURRENT_DATE - 1833, 67, 6),
  (39, 24, 2, 'Theory', CURRENT_DATE - 1821, 84, 6),
  (40, 24, 2, 'Practical', CURRENT_DATE - 1827, 85, 6),
  (41, 25, 3, 'Theory', CURRENT_DATE - 1836, 65, 6),
  (42, 25, 3, 'Practical', CURRENT_DATE - 1834, 86, 5),
  (43, 26, 2, 'Theory', CURRENT_DATE - 2540, 77, 6),
  (44, 26, 2, 'Practical', CURRENT_DATE - 2535, 57, 5),
  (45, 27, 2, 'Theory', CURRENT_DATE - 212, 74, 6),
  (46, 27, 2, 'Practical', CURRENT_DATE - 227, 71, 5),
  (47, 28, 1, 'Theory', CURRENT_DATE - 1947, 61, 5),
  (48, 28, 1, 'Practical', CURRENT_DATE - 1942, 68, 6),
  (49, 29, 2, 'Theory', CURRENT_DATE - 2153, 57, 6),
  (50, 29, 2, 'Practical', CURRENT_DATE - 2147, 89, 5),
  (51, 1, 1, 'Theory', CURRENT_DATE - 190, 87, 5),
  (52, 1, 1, 'Practical', CURRENT_DATE - 162, 64, 6),
  (53, 2, 1, 'Theory', CURRENT_DATE - 50, 90, 6),
  (54, 2, 1, 'Practical', CURRENT_DATE - 49, 57, 5),
  (55, 6, 3, 'Theory', CURRENT_DATE - 315, 73, 6),
  (56, 6, 3, 'Practical', CURRENT_DATE - 327, 73, 6),
  (57, 30, 4, 'Theory', CURRENT_DATE - 1091, 79, 5),
  (58, 30, 4, 'Practical', CURRENT_DATE - 1110, 95, 5),
  (59, 8, 2, 'Theory', CURRENT_DATE - 1822, 93, 6),
  (60, 8, 2, 'Practical', CURRENT_DATE - 1825, 82, 6),
  (61, 4, 2, 'Theory', CURRENT_DATE - 40, 72, 5),
  (62, 4, 2, 'Practical', CURRENT_DATE - 30, 38, 5),
  (63, 3, 2, 'Theory', CURRENT_DATE - 20, 81, 5),
  (64, 4, 2, 'Practical', CURRENT_DATE - 5, 61, 6),
  (65, 3, 1, 'Theory', CURRENT_DATE - 60, 44, 5),
  (66, 3, 1, 'Theory', CURRENT_DATE - 10, 66, 5),
  (67, 3, 1, 'Practical', CURRENT_DATE - 5, 70, 5);

-- ------------------------------------------------------------------
-- driving_licenses
-- ------------------------------------------------------------------
INSERT INTO driving_licenses (license_id, license_number, driver_id, category_id, issue_date, expiry_date, status, issued_by) VALUES
  (1, 'DL-2022-000001', 5, 2, CURRENT_DATE - 1500, CURRENT_DATE + 325, 'Active', 3),
  (2, 'DL-2024-000002', 6, 2, CURRENT_DATE - 900, CURRENT_DATE + 925, 'Active', 3),
  (3, 'DL-2021-000003', 7, 2, CURRENT_DATE - 2100, CURRENT_DATE + 1550, 'Active', 2),
  (4, 'DL-2025-000004', 8, 1, CURRENT_DATE - 400, CURRENT_DATE + 1425, 'Active', 2),
  (5, 'DL-2018-000005', 9, 2, CURRENT_DATE - 3000, CURRENT_DATE + 650, 'Active', 3),
  (6, 'DL-2025-000006', 10, 3, CURRENT_DATE - 700, CURRENT_DATE + 1125, 'Active', 3),
  (7, 'DL-2026-000007', 11, 2, CURRENT_DATE - 200, CURRENT_DATE + 1625, 'Active', 2),
  (8, 'DL-2024-000008', 12, 4, CURRENT_DATE - 1000, CURRENT_DATE + 95, 'Active', 3),
  (9, 'DL-2021-000009', 13, 2, CURRENT_DATE - 1900, CURRENT_DATE + 1750, 'Active', 2),
  (10, 'DL-2026-000010', 14, 1, CURRENT_DATE - 100, CURRENT_DATE + 1725, 'Active', 3),
  (11, 'DL-2026-000011', 15, 2, CURRENT_DATE - 60, CURRENT_DATE + 1765, 'Active', 2),
  (12, 'DL-2023-000012', 16, 5, CURRENT_DATE - 1300, CURRENT_DATE - 205, 'Expired', 4),
  (13, 'DL-2020-000013', 17, 2, CURRENT_DATE - 2300, CURRENT_DATE - 475, 'Expired', 3),
  (14, 'DL-2025-000014', 18, 3, CURRENT_DATE - 500, CURRENT_DATE + 1325, 'Suspended', 3),
  (15, 'DL-2023-000015', 19, 2, CURRENT_DATE - 1200, CURRENT_DATE + 625, 'Revoked', 2),
  (16, 'DL-2021-000016', 20, 1, CURRENT_DATE - 2000, CURRENT_DATE - 175, 'Expired', 4),
  (17, 'DL-2022-000017', 21, 2, CURRENT_DATE - 1750, CURRENT_DATE + 75, 'Active', 3),
  (18, 'DL-2024-000018', 22, 4, CURRENT_DATE - 800, CURRENT_DATE + 295, 'Active', 2),
  (19, 'DL-2022-000019', 23, 2, CURRENT_DATE - 1813, CURRENT_DATE + 12, 'Active', 4),
  (20, 'DL-2022-000020', 24, 2, CURRENT_DATE - 1800, CURRENT_DATE + 25, 'Active', 3),
  (21, 'DL-2022-000021', 25, 3, CURRENT_DATE - 1820, CURRENT_DATE + 5, 'Active', 2),
  (22, 'DL-2020-000022', 26, 2, CURRENT_DATE - 2500, CURRENT_DATE - 675, 'Expired', 3),
  (23, 'DL-2026-000023', 27, 2, CURRENT_DATE - 200, CURRENT_DATE + 1625, 'Active', 4),
  (24, 'DL-2021-000024', 28, 1, CURRENT_DATE - 1915, CURRENT_DATE - 90, 'Expired', 2),
  (25, 'DL-2021-000025', 29, 2, CURRENT_DATE - 2125, CURRENT_DATE - 300, 'Expired', 4),
  (26, 'DL-2026-000026', 1, 1, CURRENT_DATE - 150, CURRENT_DATE + 1675, 'Active', 3),
  (27, 'DL-2026-000027', 2, 1, CURRENT_DATE - 30, CURRENT_DATE + 1795, 'Active', 4),
  (28, 'DL-2026-000028', 6, 3, CURRENT_DATE - 300, CURRENT_DATE + 1525, 'Active', 2),
  (29, 'DL-2024-000029', 30, 4, CURRENT_DATE - 1077, CURRENT_DATE + 18, 'Active', 4),
  (30, 'DL-2022-000030', 8, 2, CURRENT_DATE - 1785, CURRENT_DATE + 40, 'Active', 2);

-- ------------------------------------------------------------------
-- vehicles
-- ------------------------------------------------------------------
INSERT INTO vehicles (vehicle_id, plate_number, chassis_number, owner_id, type_id, make, model, manufacture_year, color, registered_on, status) VALUES
  (1, 'YXY 9052', 'VF18449619923723G', 7, 3, 'Nissan', 'Sunny', 2020, 'Blue', CURRENT_DATE - 808, 'Active'),
  (2, 'JUZ 4231', 'VF57676211101401A', 5, 1, 'Honda', 'CG 125', 2014, 'Green', CURRENT_DATE - 253, 'Active'),
  (3, 'XDY 4501', 'VF48970449933734F', 11, 6, 'Toyota', 'HiAce', 2004, 'Blue', CURRENT_DATE - 423, 'Active'),
  (4, 'UAD 2653', 'SJ21859733773819G', 11, 2, 'Bajaj', 'RE Auto', 2011, 'Grey', CURRENT_DATE - 2237, 'Active'),
  (5, 'VUE 1870', 'JT87439056024709D', 1, 4, 'Nissan', 'Patrol', 2012, 'Green', CURRENT_DATE - 2028, 'Active'),
  (6, 'YLL 5792', 'MR15167919837876H', 11, 5, 'Isuzu', 'D-Max', 2023, 'Grey', CURRENT_DATE - 645, 'Stolen'),
  (7, 'SMJ 7736', 'WD52792476838964D', 7, 3, 'Toyota', 'Corolla', 2015, 'Red', CURRENT_DATE - 2482, 'Active'),
  (8, 'PCX 8438', 'VF22767290264726F', 22, 8, 'Mercedes', 'Actros', 2021, 'Red', CURRENT_DATE - 2103, 'Active'),
  (9, 'YLM 3068', 'MR83261524880342G', 3, 7, 'Higer', 'KLQ6', 2021, 'Silver', CURRENT_DATE - 535, 'Active'),
  (10, 'GAR 4046', 'WD48095764257251H', 7, 1, 'Bajaj', 'Boxer', 2017, 'Silver', CURRENT_DATE - 659, 'Active'),
  (11, 'MXN 8827', 'SJ87591190268912C', 20, 3, 'Honda', 'Civic', 2021, 'Blue', CURRENT_DATE - 689, 'Active'),
  (12, 'YVB 665', 'SJ28010329675874H', 9, 5, 'Toyota', 'Hilux', 2013, 'Silver', CURRENT_DATE - 789, 'Scrapped'),
  (13, 'ZBF 2621', 'WD14084331117964E', 14, 3, 'Toyota', 'Camry', 2024, 'Grey', CURRENT_DATE - 1004, 'Active'),
  (14, 'MUC 7729', 'MR15667244728968H', 22, 1, 'Bajaj', 'Boxer', 2017, 'Silver', CURRENT_DATE - 130, 'Active'),
  (15, 'DMV 4314', 'WD22673660168291G', 11, 6, 'Toyota', 'HiAce', 2004, 'Silver', CURRENT_DATE - 1874, 'Active'),
  (16, 'FHH 8202', 'WD74653960240317F', 7, 2, 'Bajaj', 'RE Auto', 2015, 'Silver', CURRENT_DATE - 956, 'Active'),
  (17, 'XRU 7993', 'JT21092852780816F', 3, 4, 'Toyota', 'RAV4', 2010, 'Blue', CURRENT_DATE - 747, 'Active'),
  (18, 'FGX 7203', 'WD30392380140463E', 7, 5, 'Toyota', 'Hilux', 2017, 'White', CURRENT_DATE - 1276, 'Active'),
  (19, 'NAS 8636', 'VF29417481458998B', 15, 3, 'Honda', 'Civic', 2012, 'Yellow', CURRENT_DATE - 689, 'Active'),
  (20, 'HMR 6283', 'WD21096829818513H', 20, 8, 'Isuzu', 'FTR', 2024, 'White', CURRENT_DATE - 2019, 'Active'),
  (21, 'UTT 1710', 'JT93060718464874A', 27, 7, 'Higer', 'KLQ6', 2012, 'Red', CURRENT_DATE - 387, 'Active'),
  (22, 'RVD 6428', 'WD86108876187984A', 26, 1, 'Bajaj', 'Boxer', 2024, 'Grey', CURRENT_DATE - 727, 'Active'),
  (23, 'EAD 6519', 'JT16502459661502B', 3, 3, 'Honda', 'Civic', 2009, 'Red', CURRENT_DATE - 2565, 'Active'),
  (24, 'DLZ 2610', 'MR66299472978521D', 10, 5, 'Isuzu', 'D-Max', 2019, 'Blue', CURRENT_DATE - 2205, 'Active'),
  (25, 'PBS 4183', 'SJ26006350062423H', 20, 3, 'Honda', 'Civic', 2009, 'Grey', CURRENT_DATE - 2518, 'Active'),
  (26, 'STA 8274', 'WD51468511775572D', 7, 1, 'Yamaha', 'YBR 125', 2016, 'White', CURRENT_DATE - 2235, 'Active'),
  (27, 'JPV 530', 'WD89199721640590F', 12, 6, 'Nissan', 'Urvan', 2023, 'Silver', CURRENT_DATE - 988, 'Active'),
  (28, 'UFR 6742', 'VF44381237992152D', 26, 2, 'Bajaj', 'RE Auto', 2007, 'Black', CURRENT_DATE - 309, 'Active'),
  (29, 'FTJ 6231', 'JT98789180977165B', 3, 4, 'Toyota', 'RAV4', 2012, 'Silver', CURRENT_DATE - 1932, 'Active'),
  (30, 'YBM 7750', 'SJ77761574571928A', 27, 5, 'Isuzu', 'D-Max', 2020, 'White', CURRENT_DATE - 1293, 'Active'),
  (31, 'FXC 4673', 'WD16135989358485H', 7, 3, 'Toyota', 'Corolla', 2004, 'Red', CURRENT_DATE - 1162, 'Active'),
  (32, 'ZUF 9069', 'VF17493945752165F', 21, 8, 'Mercedes', 'Actros', 2020, 'Blue', CURRENT_DATE - 1035, 'Active'),
  (33, 'RCH 615', 'WD72084136121363C', 1, 7, 'Higer', 'KLQ6', 2017, 'Green', CURRENT_DATE - 802, 'Active'),
  (34, 'FUG 8371', 'MR33775459670457H', 25, 1, 'Honda', 'CG 125', 2014, 'Green', CURRENT_DATE - 478, 'Active'),
  (35, 'MCE 9387', 'VF55375465757305C', 28, 3, 'Toyota', 'Corolla', 2020, 'Blue', CURRENT_DATE - 2127, 'Active'),
  (36, 'DEA 6318', 'WD82101070317483F', 3, 5, 'Isuzu', 'D-Max', 2019, 'Green', CURRENT_DATE - 440, 'Active');

-- ------------------------------------------------------------------
-- inspections
-- ------------------------------------------------------------------
INSERT INTO inspections (inspection_id, vehicle_id, inspector_id, inspection_date, result, odometer_km, remarks) VALUES
  (1, 1, 7, CURRENT_DATE - 20, 'Pass', 38298, 'Minor wear, acceptable'),
  (2, 1, 7, CURRENT_DATE - 515, 'Pass', 88445, 'All systems in order'),
  (3, 2, 7, CURRENT_DATE - 80, 'Fail', 71610, 'Excessive exhaust smoke'),
  (4, 3, 7, CURRENT_DATE - 650, 'Fail', 25699, 'Cracked windscreen'),
  (5, 4, 7, CURRENT_DATE - 650, 'Pass', 114879, 'Tyres within limits'),
  (6, 5, 7, CURRENT_DATE - 20, 'Fail', 33226, 'Cracked windscreen'),
  (7, 7, 8, CURRENT_DATE - 500, 'Pass', 257892, 'Tyres within limits'),
  (8, 8, 8, CURRENT_DATE - 200, 'Pass', 201889, 'Minor wear, acceptable'),
  (9, 8, 8, CURRENT_DATE - 865, 'Pass', 222452, 'Brakes and lights good'),
  (10, 9, 7, CURRENT_DATE - 200, 'Fail', 235443, 'Faulty indicators'),
  (11, 9, 7, CURRENT_DATE - 445, 'Pass', 108967, 'Brakes and lights good'),
  (12, 10, 8, CURRENT_DATE - 650, 'Pass', 189824, 'Tyres within limits'),
  (13, 10, 7, CURRENT_DATE - 665, 'Fail', 54039, 'Faulty indicators'),
  (14, 11, 8, CURRENT_DATE - 200, 'Pass', 183673, 'Brakes and lights good'),
  (15, 13, 8, CURRENT_DATE - 500, 'Pass', 201435, 'All systems in order'),
  (16, 13, 8, CURRENT_DATE - 1015, 'Pass', 227261, 'Minor wear, acceptable'),
  (17, 14, 8, CURRENT_DATE - 650, 'Conditional', 217993, 'Faulty indicators'),
  (18, 14, 7, CURRENT_DATE - 665, 'Fail', 11538, 'Excessive exhaust smoke'),
  (19, 15, 8, CURRENT_DATE - 420, 'Fail', 231907, 'Cracked windscreen'),
  (20, 15, 8, CURRENT_DATE - 1015, 'Conditional', 101383, 'Worn brake pads'),
  (21, 16, 7, CURRENT_DATE - 150, 'Pass', 136589, 'Minor wear, acceptable'),
  (22, 17, 7, CURRENT_DATE - 20, 'Conditional', 34607, 'Worn brake pads'),
  (23, 18, 8, CURRENT_DATE - 420, 'Pass', 165676, 'Tyres within limits'),
  (24, 19, 8, CURRENT_DATE - 420, 'Pass', 89423, 'All systems in order'),
  (25, 20, 8, CURRENT_DATE - 80, 'Fail', 34094, 'Worn brake pads'),
  (26, 21, 8, CURRENT_DATE - 650, 'Fail', 163830, 'Cracked windscreen'),
  (27, 22, 7, CURRENT_DATE - 45, 'Pass', 47163, 'Minor wear, acceptable'),
  (28, 23, 7, CURRENT_DATE - 420, 'Pass', 13398, 'Minor wear, acceptable'),
  (29, 23, 8, CURRENT_DATE - 785, 'Pass', 138514, 'All systems in order'),
  (30, 24, 8, CURRENT_DATE - 45, 'Pass', 55554, 'Minor wear, acceptable'),
  (31, 24, 7, CURRENT_DATE - 410, 'Pass', 119309, 'All systems in order'),
  (32, 25, 8, CURRENT_DATE - 80, 'Conditional', 75666, 'Excessive exhaust smoke'),
  (33, 26, 7, CURRENT_DATE - 150, 'Pass', 115607, 'All systems in order'),
  (34, 27, 8, CURRENT_DATE - 300, 'Fail', 69325, 'Cracked windscreen'),
  (35, 28, 7, CURRENT_DATE - 420, 'Pass', 153625, 'Tyres within limits'),
  (36, 28, 8, CURRENT_DATE - 1015, 'Fail', 116372, 'Faulty indicators'),
  (37, 29, 8, CURRENT_DATE - 650, 'Pass', 89603, 'All systems in order'),
  (38, 30, 8, CURRENT_DATE - 20, 'Pass', 190759, 'Tyres within limits'),
  (39, 31, 8, CURRENT_DATE - 300, 'Fail', 168502, 'Excessive exhaust smoke'),
  (40, 32, 8, CURRENT_DATE - 420, 'Pass', 235901, 'Minor wear, acceptable'),
  (41, 32, 8, CURRENT_DATE - 865, 'Conditional', 157264, 'Excessive exhaust smoke'),
  (42, 33, 8, CURRENT_DATE - 500, 'Pass', 116358, 'Minor wear, acceptable'),
  (43, 34, 7, CURRENT_DATE - 650, 'Conditional', 38449, 'Faulty indicators'),
  (44, 35, 8, CURRENT_DATE - 200, 'Fail', 247727, 'Faulty indicators'),
  (45, 36, 7, CURRENT_DATE - 150, 'Pass', 28422, 'Brakes and lights good'),
  (46, 10, 8, CURRENT_DATE - 353, 'Pass', 253142, 'All systems in order');

-- ------------------------------------------------------------------
-- vehicle_permits
-- ------------------------------------------------------------------
INSERT INTO vehicle_permits (permit_id, permit_number, vehicle_id, permit_type_id, issue_date, expiry_date, status, issued_by) VALUES
  (1, 'VP-2026-000001', 4, 1, CURRENT_DATE - 647, CURRENT_DATE - 282, 'Expired', 4),
  (2, 'VP-2026-000002', 4, 2, CURRENT_DATE - 350, CURRENT_DATE + 15, 'Active', 2),
  (3, 'VP-2026-000003', 7, 1, CURRENT_DATE - 497, CURRENT_DATE - 132, 'Expired', 3),
  (4, 'VP-2026-000004', 8, 1, CURRENT_DATE - 197, CURRENT_DATE + 168, 'Active', 4),
  (5, 'VP-2026-000005', 8, 2, CURRENT_DATE - 350, CURRENT_DATE + 20, 'Active', 2),
  (6, 'VP-2026-000006', 9, 1, CURRENT_DATE - 442, CURRENT_DATE - 77, 'Expired', 4),
  (7, 'VP-2026-000007', 9, 2, CURRENT_DATE - 442, CURRENT_DATE - 77, 'Expired', 2),
  (8, 'VP-2026-000008', 10, 1, CURRENT_DATE - 350, CURRENT_DATE + 25, 'Active', 4),
  (9, 'VP-2026-000009', 11, 1, CURRENT_DATE - 197, CURRENT_DATE + 168, 'Active', 3),
  (10, 'VP-2026-000010', 13, 1, CURRENT_DATE - 497, CURRENT_DATE - 132, 'Expired', 4),
  (11, 'VP-2026-000011', 16, 1, CURRENT_DATE - 147, CURRENT_DATE + 218, 'Active', 2),
  (12, 'VP-2026-000012', 16, 2, CURRENT_DATE - 147, CURRENT_DATE + 218, 'Active', 2),
  (13, 'VP-2026-000013', 18, 1, CURRENT_DATE - 417, CURRENT_DATE - 52, 'Expired', 4),
  (14, 'VP-2026-000014', 19, 1, CURRENT_DATE - 417, CURRENT_DATE - 52, 'Expired', 2),
  (15, 'VP-2026-000015', 22, 1, CURRENT_DATE - 42, CURRENT_DATE + 323, 'Active', 2),
  (16, 'VP-2026-000016', 23, 1, CURRENT_DATE - 417, CURRENT_DATE - 52, 'Expired', 3),
  (17, 'VP-2026-000017', 24, 1, CURRENT_DATE - 42, CURRENT_DATE + 323, 'Active', 2),
  (18, 'VP-2026-000018', 26, 1, CURRENT_DATE - 147, CURRENT_DATE + 218, 'Active', 4),
  (19, 'VP-2026-000019', 28, 1, CURRENT_DATE - 417, CURRENT_DATE - 52, 'Expired', 4),
  (20, 'VP-2026-000020', 28, 2, CURRENT_DATE - 417, CURRENT_DATE - 52, 'Expired', 2),
  (21, 'VP-2026-000021', 30, 1, CURRENT_DATE - 17, CURRENT_DATE + 348, 'Active', 4),
  (22, 'VP-2026-000022', 32, 1, CURRENT_DATE - 417, CURRENT_DATE - 52, 'Expired', 3),
  (23, 'VP-2026-000023', 32, 2, CURRENT_DATE - 417, CURRENT_DATE - 52, 'Expired', 3),
  (24, 'VP-2026-000024', 33, 1, CURRENT_DATE - 497, CURRENT_DATE - 132, 'Expired', 2),
  (25, 'VP-2026-000025', 36, 1, CURRENT_DATE - 147, CURRENT_DATE + 218, 'Active', 4),
  (26, 'VP-2026-000026', 2, 3, CURRENT_DATE - 5, CURRENT_DATE + 25, 'Active', 2);

-- ------------------------------------------------------------------
-- fines (amounts and demerit points are snapshots of the violation tariff)
-- ------------------------------------------------------------------
INSERT INTO fines (fine_id, ticket_number, driver_id, vehicle_id, violation_id, officer_id, issued_at, location, amount, demerit_points, due_date, status, paid_at) VALUES
  (1, 'TKT-2026-000001', 7, 1, 2, 11, (CURRENT_TIMESTAMP - INTERVAL '200 days'), 'Bo-Kenema Highway', 700, 4, CURRENT_DATE - 170, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '198 days')),
  (2, 'TKT-2026-000002', 7, 1, 3, 9, (CURRENT_TIMESTAMP - INTERVAL '120 days'), 'Hill Station', 600, 4, CURRENT_DATE - 90, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '118 days')),
  (3, 'TKT-2026-000003', 7, 1, 9, 9, (CURRENT_TIMESTAMP - INTERVAL '50 days'), 'Lumley Roundabout', 400, 2, CURRENT_DATE - 20, 'Unpaid', NULL),
  (4, 'TKT-2026-000004', 5, 2, 4, 10, (CURRENT_TIMESTAMP - INTERVAL '15 days'), 'Wellington Junction', 150, 1, CURRENT_DATE + 15, 'Unpaid', NULL),
  (5, 'TKT-2026-000005', 1, 5, 1, 10, (CURRENT_TIMESTAMP - INTERVAL '28 days'), 'Makeni Highway', 300, 2, CURRENT_DATE + 2, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '26 days')),
  (6, 'TKT-2026-000006', 14, 13, 9, 11, (CURRENT_TIMESTAMP - INTERVAL '22 days'), 'Kissy Road, Freetown', 400, 2, CURRENT_DATE + 8, 'Unpaid', NULL),
  (7, 'TKT-2026-000007', 28, 35, 4, 10, (CURRENT_TIMESTAMP - INTERVAL '330 days'), 'Bo-Kenema Highway', 150, 1, CURRENT_DATE - 300, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '328 days')),
  (8, 'TKT-2026-000008', 20, 11, 5, 9, (CURRENT_TIMESTAMP - INTERVAL '15 days'), 'Wellington Junction', 150, 1, CURRENT_DATE + 15, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '13 days')),
  (9, 'TKT-2026-000009', 3, 17, 3, 9, (CURRENT_TIMESTAMP - INTERVAL '28 days'), 'Hill Station', 600, 4, CURRENT_DATE + 2, 'Unpaid', NULL),
  (10, 'TKT-2026-000010', 1, 5, 5, 11, (CURRENT_TIMESTAMP - INTERVAL '150 days'), 'Siaka Stevens St, Freetown', 150, 1, CURRENT_DATE - 120, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '148 days')),
  (11, 'TKT-2026-000011', 3, 36, 9, 10, (CURRENT_TIMESTAMP - INTERVAL '600 days'), 'Siaka Stevens St, Freetown', 400, 2, CURRENT_DATE - 570, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '598 days')),
  (12, 'TKT-2026-000012', 20, 20, 5, 11, (CURRENT_TIMESTAMP - INTERVAL '22 days'), 'Kissy Road, Freetown', 150, 1, CURRENT_DATE + 8, 'Unpaid', NULL),
  (13, 'TKT-2026-000013', 22, 14, 7, 10, (CURRENT_TIMESTAMP - INTERVAL '6 days'), 'Kissy Road, Freetown', 400, 3, CURRENT_DATE + 24, 'Unpaid', NULL),
  (14, 'TKT-2026-000014', 27, 21, 7, 11, (CURRENT_TIMESTAMP - INTERVAL '22 days'), 'Siaka Stevens St, Freetown', 400, 3, CURRENT_DATE + 8, 'Unpaid', NULL),
  (15, 'TKT-2026-000015', 1, 5, 7, 9, (CURRENT_TIMESTAMP - INTERVAL '420 days'), 'Makeni Highway', 400, 3, CURRENT_DATE - 390, 'Overdue', NULL),
  (16, 'TKT-2026-000016', 28, 35, 1, 11, (CURRENT_TIMESTAMP - INTERVAL '3 days'), 'Hill Station', 300, 2, CURRENT_DATE + 27, 'Unpaid', NULL),
  (17, 'TKT-2026-000017', 25, 34, 10, 11, (CURRENT_TIMESTAMP - INTERVAL '240 days'), 'Makeni Highway', 800, 4, CURRENT_DATE - 210, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '238 days')),
  (18, 'TKT-2026-000018', 11, 3, 9, 10, (CURRENT_TIMESTAMP - INTERVAL '600 days'), 'Wellington Junction', 400, 2, CURRENT_DATE - 570, 'Overdue', NULL),
  (19, 'TKT-2026-000019', 11, 4, 9, 10, (CURRENT_TIMESTAMP - INTERVAL '600 days'), 'Hill Station', 400, 2, CURRENT_DATE - 570, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '598 days')),
  (20, 'TKT-2026-000020', 28, 35, 4, 11, (CURRENT_TIMESTAMP - INTERVAL '240 days'), 'Siaka Stevens St, Freetown', 150, 1, CURRENT_DATE - 210, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '238 days')),
  (21, 'TKT-2026-000021', 11, 3, 3, 9, (CURRENT_TIMESTAMP - INTERVAL '10 days'), 'Hill Station', 600, 4, CURRENT_DATE + 20, 'Paid', (CURRENT_TIMESTAMP - INTERVAL '8 days')),
  (22, 'TKT-2026-000022', 22, 8, 7, 11, (CURRENT_TIMESTAMP - INTERVAL '6 days'), 'Makeni Highway', 400, 3, CURRENT_DATE + 24, 'Unpaid', NULL);

-- ------------------------------------------------------------------
-- payments (ledger: licenses, renewals, permits and paid fines)
-- ------------------------------------------------------------------
INSERT INTO payments (payment_id, receipt_number, driver_id, payment_type, license_id, permit_id, fine_id, amount, method, paid_at, received_by) VALUES
  (1, 'RCT-1000', 5, 'License', 1, NULL, NULL, 300, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '1500 days'), 2),
  (2, 'RCT-1001', 6, 'License', 2, NULL, NULL, 300, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '900 days'), 2),
  (3, 'RCT-1002', 7, 'License', 3, NULL, NULL, 300, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '2100 days'), 2),
  (4, 'RCT-1003', 7, 'License Renewal', 3, NULL, NULL, 300, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '285 days'), 4),
  (5, 'RCT-1004', 8, 'License', 4, NULL, NULL, 150, 'Card', (CURRENT_TIMESTAMP - INTERVAL '400 days'), 3),
  (6, 'RCT-1005', 9, 'License', 5, NULL, NULL, 300, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '3000 days'), 4),
  (7, 'RCT-1006', 9, 'License Renewal', 5, NULL, NULL, 300, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '1185 days'), 3),
  (8, 'RCT-1007', 10, 'License', 6, NULL, NULL, 400, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '700 days'), 4),
  (9, 'RCT-1008', 11, 'License', 7, NULL, NULL, 300, 'Card', (CURRENT_TIMESTAMP - INTERVAL '200 days'), 3),
  (10, 'RCT-1009', 12, 'License', 8, NULL, NULL, 600, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '1000 days'), 4),
  (11, 'RCT-1010', 13, 'License', 9, NULL, NULL, 300, 'Card', (CURRENT_TIMESTAMP - INTERVAL '1900 days'), 4),
  (12, 'RCT-1011', 13, 'License Renewal', 9, NULL, NULL, 300, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '85 days'), 4),
  (13, 'RCT-1012', 14, 'License', 10, NULL, NULL, 150, 'Card', (CURRENT_TIMESTAMP - INTERVAL '100 days'), 2),
  (14, 'RCT-1013', 15, 'License', 11, NULL, NULL, 300, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '60 days'), 3),
  (15, 'RCT-1014', 16, 'License', 12, NULL, NULL, 700, 'Card', (CURRENT_TIMESTAMP - INTERVAL '1300 days'), 3),
  (16, 'RCT-1015', 17, 'License', 13, NULL, NULL, 300, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '2300 days'), 4),
  (17, 'RCT-1016', 18, 'License', 14, NULL, NULL, 400, 'Card', (CURRENT_TIMESTAMP - INTERVAL '500 days'), 4),
  (18, 'RCT-1017', 19, 'License', 15, NULL, NULL, 300, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '1200 days'), 3),
  (19, 'RCT-1018', 20, 'License', 16, NULL, NULL, 150, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '2000 days'), 3),
  (20, 'RCT-1019', 21, 'License', 17, NULL, NULL, 300, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '1750 days'), 3),
  (21, 'RCT-1020', 22, 'License', 18, NULL, NULL, 600, 'Card', (CURRENT_TIMESTAMP - INTERVAL '800 days'), 4),
  (22, 'RCT-1021', 23, 'License', 19, NULL, NULL, 300, 'Card', (CURRENT_TIMESTAMP - INTERVAL '1813 days'), 2),
  (23, 'RCT-1022', 24, 'License', 20, NULL, NULL, 300, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '1800 days'), 4),
  (24, 'RCT-1023', 25, 'License', 21, NULL, NULL, 400, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '1820 days'), 3),
  (25, 'RCT-1024', 26, 'License', 22, NULL, NULL, 300, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '2500 days'), 3),
  (26, 'RCT-1025', 27, 'License', 23, NULL, NULL, 300, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '200 days'), 3),
  (27, 'RCT-1026', 28, 'License', 24, NULL, NULL, 150, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '1915 days'), 4),
  (28, 'RCT-1027', 29, 'License', 25, NULL, NULL, 300, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '2125 days'), 3),
  (29, 'RCT-1028', 1, 'License', 26, NULL, NULL, 150, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '150 days'), 2),
  (30, 'RCT-1029', 2, 'License', 27, NULL, NULL, 150, 'Card', (CURRENT_TIMESTAMP - INTERVAL '30 days'), 4),
  (31, 'RCT-1030', 6, 'License', 28, NULL, NULL, 400, 'Card', (CURRENT_TIMESTAMP - INTERVAL '300 days'), 3),
  (32, 'RCT-1031', 30, 'License', 29, NULL, NULL, 600, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '1077 days'), 4),
  (33, 'RCT-1032', 8, 'License', 30, NULL, NULL, 300, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '1785 days'), 3),
  (34, 'RCT-1033', 11, 'Vehicle Permit', NULL, 1, NULL, 250, 'Card', (CURRENT_TIMESTAMP - INTERVAL '647 days'), 4),
  (35, 'RCT-1034', 11, 'Vehicle Permit', NULL, 2, NULL, 500, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '350 days'), 2),
  (36, 'RCT-1035', 7, 'Vehicle Permit', NULL, 3, NULL, 250, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '497 days'), 3),
  (37, 'RCT-1036', 22, 'Vehicle Permit', NULL, 4, NULL, 250, 'Card', (CURRENT_TIMESTAMP - INTERVAL '197 days'), 2),
  (38, 'RCT-1037', 22, 'Vehicle Permit', NULL, 5, NULL, 500, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '350 days'), 2),
  (39, 'RCT-1038', 3, 'Vehicle Permit', NULL, 6, NULL, 250, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '442 days'), 4),
  (40, 'RCT-1039', 3, 'Vehicle Permit', NULL, 7, NULL, 500, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '442 days'), 2),
  (41, 'RCT-1040', 7, 'Vehicle Permit', NULL, 8, NULL, 250, 'Card', (CURRENT_TIMESTAMP - INTERVAL '350 days'), 4),
  (42, 'RCT-1041', 20, 'Vehicle Permit', NULL, 9, NULL, 250, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '197 days'), 2),
  (43, 'RCT-1042', 14, 'Vehicle Permit', NULL, 10, NULL, 250, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '497 days'), 3),
  (44, 'RCT-1043', 7, 'Vehicle Permit', NULL, 11, NULL, 250, 'Card', (CURRENT_TIMESTAMP - INTERVAL '147 days'), 3),
  (45, 'RCT-1044', 7, 'Vehicle Permit', NULL, 12, NULL, 500, 'Card', (CURRENT_TIMESTAMP - INTERVAL '147 days'), 3),
  (46, 'RCT-1045', 7, 'Vehicle Permit', NULL, 13, NULL, 250, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '417 days'), 2),
  (47, 'RCT-1046', 15, 'Vehicle Permit', NULL, 14, NULL, 250, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '417 days'), 3),
  (48, 'RCT-1047', 26, 'Vehicle Permit', NULL, 15, NULL, 250, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '42 days'), 2),
  (49, 'RCT-1048', 3, 'Vehicle Permit', NULL, 16, NULL, 250, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '417 days'), 4),
  (50, 'RCT-1049', 10, 'Vehicle Permit', NULL, 17, NULL, 250, 'Card', (CURRENT_TIMESTAMP - INTERVAL '42 days'), 4),
  (51, 'RCT-1050', 7, 'Vehicle Permit', NULL, 18, NULL, 250, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '147 days'), 4),
  (52, 'RCT-1051', 26, 'Vehicle Permit', NULL, 19, NULL, 250, 'Card', (CURRENT_TIMESTAMP - INTERVAL '417 days'), 2),
  (53, 'RCT-1052', 26, 'Vehicle Permit', NULL, 20, NULL, 500, 'Card', (CURRENT_TIMESTAMP - INTERVAL '417 days'), 4),
  (54, 'RCT-1053', 27, 'Vehicle Permit', NULL, 21, NULL, 250, 'Card', (CURRENT_TIMESTAMP - INTERVAL '17 days'), 3),
  (55, 'RCT-1054', 21, 'Vehicle Permit', NULL, 22, NULL, 250, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '417 days'), 4),
  (56, 'RCT-1055', 21, 'Vehicle Permit', NULL, 23, NULL, 500, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '417 days'), 2),
  (57, 'RCT-1056', 1, 'Vehicle Permit', NULL, 24, NULL, 250, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '497 days'), 2),
  (58, 'RCT-1057', 3, 'Vehicle Permit', NULL, 25, NULL, 250, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '147 days'), 3),
  (59, 'RCT-1058', 5, 'Vehicle Permit', NULL, 26, NULL, 100, 'Card', (CURRENT_TIMESTAMP - INTERVAL '5 days'), 3),
  (60, 'RCT-1059', 7, 'Fine', NULL, NULL, 1, 700, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '198 days'), 2),
  (61, 'RCT-1060', 7, 'Fine', NULL, NULL, 2, 600, 'Card', (CURRENT_TIMESTAMP - INTERVAL '118 days'), 4),
  (62, 'RCT-1061', 1, 'Fine', NULL, NULL, 5, 300, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '26 days'), 3),
  (63, 'RCT-1062', 28, 'Fine', NULL, NULL, 7, 150, 'Mobile Money', (CURRENT_TIMESTAMP - INTERVAL '328 days'), 3),
  (64, 'RCT-1063', 20, 'Fine', NULL, NULL, 8, 150, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '13 days'), 2),
  (65, 'RCT-1064', 1, 'Fine', NULL, NULL, 10, 150, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '148 days'), 2),
  (66, 'RCT-1065', 3, 'Fine', NULL, NULL, 11, 400, 'Bank Transfer', (CURRENT_TIMESTAMP - INTERVAL '598 days'), 3),
  (67, 'RCT-1066', 25, 'Fine', NULL, NULL, 17, 800, 'Card', (CURRENT_TIMESTAMP - INTERVAL '238 days'), 3),
  (68, 'RCT-1067', 11, 'Fine', NULL, NULL, 19, 400, 'Card', (CURRENT_TIMESTAMP - INTERVAL '598 days'), 4),
  (69, 'RCT-1068', 28, 'Fine', NULL, NULL, 20, 150, 'Cash', (CURRENT_TIMESTAMP - INTERVAL '238 days'), 2),
  (70, 'RCT-1069', 11, 'Fine', NULL, NULL, 21, 600, 'Card', (CURRENT_TIMESTAMP - INTERVAL '8 days'), 3);

-- ------------------------------------------------------------------
-- license_renewals
-- ------------------------------------------------------------------
INSERT INTO license_renewals (renewal_id, license_id, previous_expiry, new_expiry, renewed_on, renewed_by, payment_id) VALUES
  (1, 3, CURRENT_DATE - 275, CURRENT_DATE + 1550, CURRENT_DATE - 285, 2, 4),
  (2, 5, CURRENT_DATE - 1175, CURRENT_DATE + 650, CURRENT_DATE - 1185, 4, 7),
  (3, 9, CURRENT_DATE - 75, CURRENT_DATE + 1750, CURRENT_DATE - 85, 2, 12);

-- ------------------------------------------------------------------
-- Re-synchronise the SERIAL / sequence counters after inserting explicit IDs
-- ------------------------------------------------------------------
DO $$ BEGIN
    PERFORM setval(pg_get_serial_sequence('districts','district_id'), (SELECT MAX(district_id) FROM districts));
    PERFORM setval(pg_get_serial_sequence('officers','officer_id'), (SELECT MAX(officer_id) FROM officers));
    PERFORM setval(pg_get_serial_sequence('drivers','driver_id'), (SELECT MAX(driver_id) FROM drivers));
    PERFORM setval(pg_get_serial_sequence('license_categories','category_id'), (SELECT MAX(category_id) FROM license_categories));
    PERFORM setval(pg_get_serial_sequence('driving_tests','test_id'), (SELECT MAX(test_id) FROM driving_tests));
    PERFORM setval(pg_get_serial_sequence('driving_licenses','license_id'), (SELECT MAX(license_id) FROM driving_licenses));
    PERFORM setval(pg_get_serial_sequence('vehicle_types','type_id'), (SELECT MAX(type_id) FROM vehicle_types));
    PERFORM setval(pg_get_serial_sequence('vehicles','vehicle_id'), (SELECT MAX(vehicle_id) FROM vehicles));
    PERFORM setval(pg_get_serial_sequence('permit_types','permit_type_id'), (SELECT MAX(permit_type_id) FROM permit_types));
    PERFORM setval(pg_get_serial_sequence('vehicle_permits','permit_id'), (SELECT MAX(permit_id) FROM vehicle_permits));
    PERFORM setval(pg_get_serial_sequence('inspections','inspection_id'), (SELECT MAX(inspection_id) FROM inspections));
    PERFORM setval(pg_get_serial_sequence('violation_types','violation_id'), (SELECT MAX(violation_id) FROM violation_types));
    PERFORM setval(pg_get_serial_sequence('fines','fine_id'), (SELECT MAX(fine_id) FROM fines));
    PERFORM setval(pg_get_serial_sequence('payments','payment_id'), (SELECT MAX(payment_id) FROM payments));
    PERFORM setval(pg_get_serial_sequence('license_renewals','renewal_id'), (SELECT MAX(renewal_id) FROM license_renewals));
    PERFORM setval('seq_license_no', 1030);
    PERFORM setval('seq_permit_no',  1026);
    PERFORM setval('seq_receipt_no', 1070);
    PERFORM setval('seq_ticket_no',  1022);
END $$;
