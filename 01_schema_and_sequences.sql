BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE AUDIT_LOG CASCADE CONSTRAINTS';
   EXECUTE IMMEDIATE 'DROP TABLE TRANSACTIONS CASCADE CONSTRAINTS';
   EXECUTE IMMEDIATE 'DROP TABLE ACCOUNTS CASCADE CONSTRAINTS';
   EXECUTE IMMEDIATE 'DROP TABLE CUSTOMERS CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE CUSTOMERS (
    customer_id   NUMBER PRIMARY KEY,
    name          VARCHAR2(100) NOT NULL,
    phone         VARCHAR2(15),
    email         VARCHAR2(100),
    kyc_status    VARCHAR2(10) DEFAULT 'PENDING' CHECK (kyc_status IN ('PENDING', 'APPROVED', 'REJECTED'))
);

CREATE TABLE ACCOUNTS (
    account_id    NUMBER PRIMARY KEY,
    customer_id   NUMBER REFERENCES CUSTOMERS(customer_id),
    account_type  VARCHAR2(20) CHECK (account_type IN ('SAVINGS', 'CURRENT', 'LOAN')),
    balance       NUMBER(15,2) DEFAULT 0 CHECK (balance >= 0),
    status        VARCHAR2(10) DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'FROZEN', 'CLOSED')),
    opened_date   DATE DEFAULT SYSDATE,
    last_txn_date DATE
);

CREATE TABLE TRANSACTIONS (
    txn_id        NUMBER PRIMARY KEY,
    account_id    NUMBER REFERENCES ACCOUNTS(account_id),
    txn_type      VARCHAR2(20),
    amount        NUMBER(15,2) NOT NULL,
    txn_date      DATE DEFAULT SYSDATE,
    description   VARCHAR2(200),
    running_balance NUMBER(15,2)
);

CREATE TABLE AUDIT_LOG (
    log_id        NUMBER PRIMARY KEY,
    txn_id        NUMBER,
    account_id    NUMBER,
    action        VARCHAR2(500),
    log_timestamp DATE DEFAULT SYSDATE,
    performed_by  VARCHAR2(30) DEFAULT USER
);

-- Sequences
CREATE SEQUENCE seq_customer START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_account  START WITH 100 INCREMENT BY 1;
CREATE SEQUENCE seq_txn      START WITH 1000 INCREMENT BY 1;
CREATE SEQUENCE seq_log      START WITH 1 INCREMENT BY 1;
