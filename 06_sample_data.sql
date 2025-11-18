DECLARE
    v_cust_id NUMBER;
    v_acc1 NUMBER;
    v_acc2 NUMBER;
BEGIN
    BANK_PKG.new_customer('Avyaan Verma', '9877869363', 'avyaanver@gmail.com', v_cust_id);
    BANK_PKG.open_account(v_cust_id, 'SAVINGS', 10000, v_acc1);
    BANK_PKG.open_account(v_cust_id, 'CURRENT', 5000, v_acc2);
    
    BANK_PKG.deposit(v_acc1, 25000);
    BANK_PKG.transfer(v_acc1, v_acc2, 8000);
    
    DBMS_OUTPUT.PUT_LINE('Sample data loaded');
END;
/

-- Test pipelined function
SELECT * FROM TABLE(BANK_PKG.top_high_value_customers);