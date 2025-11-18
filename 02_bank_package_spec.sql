CREATE OR REPLACE PACKAGE BANK_PKG AS

    -- Custom exception
    e_insufficient_funds EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_insufficient_funds, -20001);
    e_account_frozen     EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_account_frozen, -20002);
    e_kyc_pending        EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_kyc_pending, -20003);

    PROCEDURE new_customer(p_name VARCHAR2, p_phone VARCHAR2, p_email VARCHAR2, p_customer_id OUT NUMBER);
    
    PROCEDURE open_account(p_customer_id NUMBER, p_account_type VARCHAR2, p_initial_deposit NUMBER DEFAULT 0, p_account_id OUT NUMBER);
    
    PROCEDURE deposit(p_account_id NUMBER, p_amount NUMBER, p_description VARCHAR2 DEFAULT 'Deposit');
    
    PROCEDURE withdraw(p_account_id NUMBER, p_amount NUMBER, p_description VARCHAR2 DEFAULT 'Withdrawal');
    
    PROCEDURE transfer(p_from_acc NUMBER, p_to_acc NUMBER, p_amount NUMBER, p_description VARCHAR2 DEFAULT 'Transfer');
    
    FUNCTION get_balance(p_account_id NUMBER) RETURN NUMBER;
    
    FUNCTION get_account_statement(p_account_id NUMBER, p_from_date DATE DEFAULT SYSDATE-30) RETURN SYS_REFCURSOR;
    
    PROCEDURE apply_monthly_interest(p_rate NUMBER DEFAULT 4.0);
    
    -- Pipelined function for top customers report
    TYPE t_top_customer IS RECORD (
        customer_id   NUMBER,
        name          VARCHAR2(100),
        total_balance NUMBER(15,2),
        rank_pos      NUMBER
    );
    TYPE t_top_customers IS TABLE OF t_top_customer;
    
    FUNCTION top_high_value_customers RETURN t_top_customers PIPELINED;
    
END BANK_PKG;
/