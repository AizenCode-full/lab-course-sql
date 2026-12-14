CREATE TABLE clients (
    client_id INTEGER PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    full_name VARCHAR(150) NOT NULL,
    inn VARCHAR(14) NOT NULL UNIQUE CHECK (LENGTH(inn) = 14),
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' 
        CHECK (status IN ('ACTIVE', 'BLOCKED')),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE accounts (
    account_id INTEGER PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    account_number VARCHAR(16) NOT NULL UNIQUE CHECK (LENGTH(account_number) = 16),
    client_id INTEGER NOT NULL REFERENCES clients(client_id) ON DELETE RESTRICT,
    currency CHAR(3) NOT NULL CHECK (currency IN ('KGS', 'USD', 'EUR')),
    balance NUMERIC(15, 2) NOT NULL DEFAULT 0.00 CHECK (balance >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' 
        CHECK (status IN ('ACTIVE', 'FROZEN', 'CLOSED'))
);

CREATE TABLE transactions_log (
    tx_id BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    sender_account_id INTEGER NOT NULL REFERENCES accounts(account_id) ON DELETE RESTRICT,
    receiver_account_id INTEGER NOT NULL REFERENCES accounts(account_id) ON DELETE RESTRICT,
    amount NUMERIC(15, 2) NOT NULL CHECK (amount > 0),
    status VARCHAR(20) NOT NULL CHECK (status IN ('SUCCESS', 'FAILED')),
    description TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_different_accounts CHECK (sender_account_id <> receiver_account_id)
);

CREATE TABLE audit_security_log (
    audit_id BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    account_number VARCHAR(16),
    attempted_action VARCHAR(100) NOT NULL,
    error_message TEXT NOT NULL,
    logged_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
