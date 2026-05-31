-- Триггеры
CREATE OR REPLACE TRIGGER trg_cust_audit
AFTER INSERT OR UPDATE OR DELETE ON customers
FOR EACH ROW
DECLARE
    v_op VARCHAR2(10);
BEGIN
    IF INSERTING THEN v_op := 'INSERT';
    ELSIF UPDATING THEN v_op := 'UPDATE';
    ELSIF DELETING THEN v_op := 'DELETE';
    END IF;

    INSERT INTO audit_log(entity_name, operation_type, record_id, old_data)
    VALUES('CUSTOMERS', v_op, 
           CASE WHEN v_op = 'INSERT' THEN :NEW.customer_id ELSE :OLD.customer_id END,
           CASE WHEN v_op = 'INSERT' THEN NULL 
                ELSE 'full_name='||:OLD.full_name||';phone='||:OLD.phone||';address='||:OLD.address||';age='||TO_CHAR(:OLD.age) 
           END);
END;
/

CREATE OR REPLACE TRIGGER trg_presc_audit
AFTER INSERT OR UPDATE OR DELETE ON prescriptions
FOR EACH ROW
DECLARE
    v_op VARCHAR2(10);
BEGIN
    IF INSERTING THEN v_op := 'INSERT';
    ELSIF UPDATING THEN v_op := 'UPDATE';
    ELSIF DELETING THEN v_op := 'DELETE';
    END IF;

    INSERT INTO audit_log(entity_name, operation_type, record_id, old_data)
    VALUES('PRESCRIPTIONS', v_op, 
           CASE WHEN v_op = 'INSERT' THEN :NEW.prescription_id ELSE :OLD.prescription_id END,
           CASE WHEN v_op = 'INSERT' THEN NULL 
                ELSE 'customer_id='||:OLD.customer_id||';doctor_name='||:OLD.doctor_name||';diagnosis='||:OLD.diagnosis||';medicine_id='||TO_CHAR(:OLD.medicine_id)||';quantity='||TO_CHAR(:OLD.quantity_requested) 
           END);
END;
/

CREATE OR REPLACE TRIGGER trg_order_audit
AFTER INSERT OR UPDATE OR DELETE ON orders
FOR EACH ROW
DECLARE
    v_op VARCHAR2(10);
BEGIN
    IF INSERTING THEN v_op := 'INSERT';
    ELSIF UPDATING THEN v_op := 'UPDATE';
    ELSIF DELETING THEN v_op := 'DELETE';
    END IF;

    INSERT INTO audit_log(entity_name, operation_type, record_id, old_data)
    VALUES('ORDERS', v_op, 
           CASE WHEN v_op = 'INSERT' THEN :NEW.order_id ELSE :OLD.order_id END,
           CASE WHEN v_op = 'INSERT' THEN NULL 
                ELSE 'prescription_id='||TO_CHAR(:OLD.prescription_id)||';medicine_id='||TO_CHAR(:OLD.medicine_id)||';status='||:OLD.status||';deadline='||TO_CHAR(:OLD.pickup_deadline, 'YYYY-MM-DD HH24:MI:SS') 
           END);
END;
/