INSERT INTO users (
    email,
    password,
    full_name,
    phone,
    address,
    date_of_birth,
    role,
    is_active
) VALUES
(
    'admin@example.com',
    'password123',
    'Admin User',
    '0900000001',
    'Hanoi',
    '1990-01-01',
    'admin',
    true
),
(
    'manager@example.com',
    'password123',
    'Manager User',
    '0900000002',
    'Ho Chi Minh City',
    '1992-05-10',
    'manager',
    true
),
(
    'staff1@example.com',
    'password123',
    'Staff One',
    '0900000003',
    'Da Nang',
    '1995-08-20',
    'staff',
    true
),
(
    'staff2@example.com',
    'password123',
    'Staff Two',
    '0900000004',
    'Can Tho',
    '1996-03-15',
    'staff',
    true
),
(
    'inactive@example.com',
    'password123',
    'Inactive User',
    '0900000005',
    'Hai Phong',
    '1994-11-30',
    'staff',
    false
);
