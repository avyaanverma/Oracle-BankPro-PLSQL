BEGIN
    DBMS_SCHEDULER.CREATE_JOB (
        job_name        => 'MONTHLY_INTEREST_JOB',
        job_type        => 'PLSQL_BLOCK',
        job_action      => 'BEGIN BANK_PKG.apply_monthly_interest(4.0); END;',
        start_date      => TRUNC(ADD_MONTHS(SYSDATE,1),'MM'), -- next month 1st
        repeat_interval => 'FREQ=MONTHLY; BYMONTHDAY=1',
        enabled         => TRUE,
        comments        => 'Apply monthly savings interest'
    );
    
    DBMS_SCHEDULER.CREATE_JOB (
        job_name        => 'INACTIVE_ACCOUNT_DETECT',
        job_type        => 'PLSQL_BLOCK',
        job_action      => q'[
            UPDATE ACCOUNTS 
            SET status = 'FROZEN'
            WHERE last_txn_date < ADD_MONTHS(SYSDATE, -6)
            AND status = 'ACTIVE';
        ]',
        repeat_interval => 'FREQ=MONTHLY; BYMONTHDAY=15',
        enabled         => TRUE
    );
END;
/