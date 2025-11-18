
-- Audit trigger (autonomous for independence)
CREATE OR REPLACE TRIGGER trg_audit_txn
AFTER INSERT ON TRANSACTIONS
FOR EACH ROW
DECLARE
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO AUDIT_LOG(log_id, txn_id, account_id, action)
    VALUES(seq_log.NEXTVAL, :NEW.txn_id, :NEW.account_id,
           USER || ' performed ' || :NEW.txn_type || ' of ' || :NEW.amount || 
           ' - New balance: ' || :NEW.running_balance);
    COMMIT;
END;
/

-- Business rule: prevent overdraft on CURRENT accounts > 10000
CREATE OR REPLACE TRIGGER trg_prevent_large_overdraft
BEFORE UPDATE OF balance ON ACCOUNTS
FOR EACH ROW
WHEN (NEW.account_type = 'CURRENT' AND NEW.balance < -10000)
BEGIN
    RAISE_APPLICATION_ERROR(-20005, 'Overdraft limit exceeded');
END;
/

-- Update last_txn_date automatically
CREATE OR REPLACE TRIGGER trg_update_last_txn
BEFORE UPDATE OF balance ON ACCOUNTS
FOR EACH ROW
BEGIN
    :NEW.last_txn_date := SYSDATE;
END;
/