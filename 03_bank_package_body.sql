CREATE OR REPLACE PACKAGE BODY BANK_PKG AS

    PROCEDURE new_customer(p_name VARCHAR2, p_phone VARCHAR2, p_email VARCHAR2, p_customer_id OUT NUMBER) IS
    BEGIN
        p_customer_id := seq_customer.NEXTVAL;
        INSERT INTO CUSTOMERS(customer_id, name, phone, email)
        VALUES(p_customer_id, p_name, p_phone, p_email);
        COMMIT;
 END;

    PROCEDURE open_account(p_customer_id NUMBER, p_account_type VARCHAR2, p_initial_deposit NUMBER DEFAULT 0, p_account_id OUT NUMBER) IS
    BEGIN
        SELECT seq_account.NEXTVAL INTO p_account_id FROM dual;
        
        INSERT INTO ACCOUNTS(account_id, customer_id, account_type, balance)
        VALUES(p_account_id, p_customer_id, UPPER(p_account_type), p_initial_deposit);
        
        IF p_initial_deposit > 0 THEN
            deposit(p_account_id, p_initial_deposit, 'Initial Deposit');
        END IF;
        
        COMMIT;
    END;

    PROCEDURE deposit(p_account_id NUMBER, p_amount NUMBER, p_description VARCHAR2 DEFAULT 'Deposit') IS
        v_balance ACCOUNTS.balance%TYPE;
    BEGIN
        IF p_amount <= 0 THEN
            RAISE_APPLICATION_ERROR(-20010, 'Deposit amount must be positive');
        END IF;
        
        UPDATE ACCOUNTS 
        SET balance = balance + p_amount,
            last_txn_date = SYSDATE
        WHERE account_id = p_account_id
        RETURNING balance INTO v_balance;
        
        INSERT INTO TRANSACTIONS(txn_id, account_id, txn_type, amount, description, running_balance)
        VALUES(seq_txn.NEXTVAL, p_account_id, 'DEPOSIT', p_amount, p_description, v_balance);
        
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN ROLLBACK;
 RAISE;
    END;

    PROCEDURE withdraw(p_account_id NUMBER, p_amount NUMBER, p_description VARCHAR2 DEFAULT 'Withdrawal') IS
        v_balance ACCOUNTS.balance%TYPE;
        v_status  ACCOUNTS.status%TYPE;
        v_kyc    CUSTOMERS.kyc_status%TYPE;
    BEGIN
        IF p_amount <= 0 THEN
            RAISE_APPLICATION_ERROR(-20010, 'Withdrawal amount must be positive');
        END IF;
        
        SELECT a.balance, a.status, c.kyc_status
        INTO v_balance, v_status, v_kyc
        FROM ACCOUNTS a
        JOIN CUSTOMERS c ON a.customer_id = c.customer_id
        WHERE a.account_id = p_account_id;
        
        IF v_status = 'FROZEN' THEN
            RAISE e_account_frozen;
        END IF;
        
        IF v_kyc != 'APPROVED' THEN
            RAISE e_kyc_pending;
        END IF;
        
        IF v_balance < p_amount THEN
            RAISE e_insufficient_funds;
        END IF;
        
        UPDATE ACCOUNTS 
        SET balance = balance - p_amount,
            last_txn_date = SYSDATE
        WHERE account_id = p_account_id
        RETURNING balance INTO v_balance;
        
        INSERT INTO TRANSACTIONS(txn_id, account_id, txn_type, amount, description, running_balance)
        VALUES(seq_txn.NEXTVAL, p_account_id, 'WITHDRAWAL', p_amount, p_description, v_balance);
        
        COMMIT;
    EXCEPTION
        WHEN e_insufficient_funds THEN RAISE_APPLICATION_ERROR(-20001, 'Insufficient funds');
        WHEN e_account_frozen     THEN RAISE_APPLICATION_ERROR(-20002, 'Account is frozen');
        WHEN e_kyc_pending        THEN RAISE_APPLICATION_ERROR(-20003, 'KYC not approved');
        WHEN OTHERS THEN ROLLBACK; RAISE;
    END;

    PROCEDURE transfer(p_from_acc NUMBER, p_to_acc NUMBER, p_amount NUMBER, p_description VARCHAR2 DEFAULT 'Transfer') IS
    BEGIN
        -- Withdraw from source
        withdraw(p_from_acc, p_amount, 'Transfer Out – ' || p_description);
        
        -- Deposit to target
        deposit(p_to_acc, p_amount, 'Transfer In – ' || p_description);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE_APPLICATION_ERROR(-20004, 'Transfer failed: ' || SQLERRM);
    END;

    FUNCTION get_balance(p_account_id NUMBER) RETURN NUMBER IS
        v_balance ACCOUNTS.balance%TYPE;
    BEGIN
        SELECT balance INTO v_balance FROM ACCOUNTS WHERE account_id = p_account_id;
        RETURN v_balance;
    END;

    FUNCTION get_account_statement(p_account_id NUMBER, p_from_date DATE DEFAULT SYSDATE-30) RETURN SYS_REFCURSOR IS
        v_cur SYS_REFCURSOR;
    BEGIN
        OPEN v_cur FOR
            SELECT txn_date, txn_type, amount, running_balance, description
            FROM TRANSACTIONS
            WHERE account_id = p_account_id
            AND txn_date >= p_from_date
            ORDER BY txn_date DESC;
        RETURN v_cur;
    END;

    PROCEDURE apply_monthly_interest(p_rate NUMBER DEFAULT 4.0) IS
        TYPE t_acc IS TABLE OF ACCOUNTS%ROWTYPE;
        v_accounts t_acc;
        v_start_time NUMBER;
    BEGIN
        v_start_time := DBMS_UTILITY.get_time;
        
        SELECT * BULK COLLECT INTO v_accounts
        FROM ACCOUNTS 
        WHERE account_type = 'SAVINGS' AND status = 'ACTIVE';
        
        FORALL i IN 1..v_accounts.COUNT
            UPDATE ACCOUNTS 
            SET balance = balance + (balance * p_rate / 1200),  -- monthly compound
                last_txn_date = SYSDATE
            WHERE account_id = v_accounts(i).account_id;
        
        DBMS_OUTPUT.PUT_LINE('Interest applied to ' || v_accounts.COUNT || ' accounts in ' || 
            (DBMS_UTILITY.get_time - v_start_time)/100 || ' seconds');
        
        COMMIT;
    END;

    FUNCTION top_high_value_customers RETURN t_top_customers PIPELINED IS
    BEGIN
        FOR rec IN (
            SELECT c.customer_id, c.name, 
                   SUM(a.balance) total_balance,
                   RANK() OVER (ORDER BY SUM(a.balance) DESC) rank_pos
            FROM CUSTOMERS c
            JOIN ACCOUNTS a ON c.customer_id = a.customer_id
            GROUP BY c.customer_id, c.name
            HAVING SUM(a.balance) > 0
            ORDER BY total_balance DESC
        ) LOOP
            PIPE ROW (rec);
        END LOOP;
        RETURN;
    END;

END BANK_PKG;
/

