-- Пакет CRUD
CREATE OR REPLACE PACKAGE pkg_pharmacy_ops AS
    PROCEDURE ins_customer(p_name VARCHAR2, p_phone VARCHAR2, p_addr VARCHAR2, p_age NUMBER);
    PROCEDURE upd_customer(p_id NUMBER, p_name VARCHAR2, p_phone VARCHAR2, p_addr VARCHAR2, p_age NUMBER);
    PROCEDURE del_customer(p_id NUMBER);
    PROCEDURE ins_prescription(p_cust_id NUMBER, p_doc_name VARCHAR2, p_diag VARCHAR2, p_med_id NUMBER, p_qty NUMBER);
    PROCEDURE upd_prescription(p_id NUMBER, p_cust_id NUMBER, p_doc_name VARCHAR2, p_diag VARCHAR2, p_med_id NUMBER, p_qty NUMBER);
    PROCEDURE del_prescription(p_id NUMBER);
    PROCEDURE ins_order(p_presc_id NUMBER, p_med_id NUMBER, p_status VARCHAR2, p_deadline TIMESTAMP);
    PROCEDURE upd_order(p_id NUMBER, p_presc_id NUMBER, p_med_id NUMBER, p_status VARCHAR2, p_deadline TIMESTAMP);
    PROCEDURE del_order(p_id NUMBER);
END pkg_pharmacy_ops;
/

CREATE OR REPLACE PACKAGE BODY pkg_pharmacy_ops AS
    PROCEDURE ins_customer(p_name VARCHAR2, p_phone VARCHAR2, p_addr VARCHAR2, p_age NUMBER) IS
    BEGIN INSERT INTO customers(full_name, phone, address, age) VALUES(p_name, p_phone, p_addr, p_age); END;
    PROCEDURE upd_customer(p_id NUMBER, p_name VARCHAR2, p_phone VARCHAR2, p_addr VARCHAR2, p_age NUMBER) IS
    BEGIN UPDATE customers SET full_name=p_name, phone=p_phone, address=p_addr, age=p_age WHERE customer_id=p_id; END;
    PROCEDURE del_customer(p_id NUMBER) IS
    BEGIN DELETE FROM customers WHERE customer_id=p_id; END;
    PROCEDURE ins_prescription(p_cust_id NUMBER, p_doc_name VARCHAR2, p_diag VARCHAR2, p_med_id NUMBER, p_qty NUMBER) IS
    BEGIN INSERT INTO prescriptions(customer_id, doctor_name, diagnosis, medicine_id, quantity_requested) VALUES(p_cust_id, p_doc_name, p_diag, p_med_id, p_qty); END;
    PROCEDURE upd_prescription(p_id NUMBER, p_cust_id NUMBER, p_doc_name VARCHAR2, p_diag VARCHAR2, p_med_id NUMBER, p_qty NUMBER) IS
    BEGIN UPDATE prescriptions SET customer_id=p_cust_id, doctor_name=p_doc_name, diagnosis=p_diag, medicine_id=p_med_id, quantity_requested=p_qty WHERE prescription_id=p_id; END;
    PROCEDURE del_prescription(p_id NUMBER) IS
    BEGIN DELETE FROM prescriptions WHERE prescription_id=p_id; END;
    PROCEDURE ins_order(p_presc_id NUMBER, p_med_id NUMBER, p_status VARCHAR2, p_deadline TIMESTAMP) IS
    BEGIN INSERT INTO orders(prescription_id, medicine_id, status, pickup_deadline) VALUES(p_presc_id, p_med_id, p_status, p_deadline); END;
    PROCEDURE upd_order(p_id NUMBER, p_presc_id NUMBER, p_med_id NUMBER, p_status VARCHAR2, p_deadline TIMESTAMP) IS
    BEGIN UPDATE orders SET prescription_id=p_presc_id, medicine_id=p_med_id, status=p_status, pickup_deadline=p_deadline WHERE order_id=p_id; END;
    PROCEDURE del_order(p_id NUMBER) IS
    BEGIN DELETE FROM orders WHERE order_id=p_id; END;
END pkg_pharmacy_ops;
/

-- Пакет Аудит
CREATE OR REPLACE PACKAGE pkg_audit_mgmt AS
    PROCEDURE view_logs(p_start_date TIMESTAMP DEFAULT NULL, p_end_date TIMESTAMP DEFAULT NULL, p_op_type VARCHAR2 DEFAULT NULL, p_cur OUT SYS_REFCURSOR);
    PROCEDURE undo_operation(p_log_id NUMBER, p_result OUT VARCHAR2);
    PROCEDURE get_summary_report(p_flag1 BOOLEAN DEFAULT FALSE, p_flag2 BOOLEAN DEFAULT FALSE, p_flag3 BOOLEAN DEFAULT FALSE, p_cur OUT SYS_REFCURSOR);
END pkg_audit_mgmt;
/

CREATE OR REPLACE PACKAGE BODY pkg_audit_mgmt AS
    PROCEDURE view_logs(p_start_date TIMESTAMP DEFAULT NULL, p_end_date TIMESTAMP DEFAULT NULL, p_op_type VARCHAR2 DEFAULT NULL, p_cur OUT SYS_REFCURSOR) IS
    BEGIN
        OPEN p_cur FOR SELECT log_id, entity_name, operation_type, record_id, event_date FROM audit_log
        WHERE (p_start_date IS NULL OR event_date >= p_start_date) AND (p_end_date IS NULL OR event_date <= p_end_date)
        AND (p_op_type IS NULL OR operation_type = p_op_type) ORDER BY event_date DESC;
    END;

    PROCEDURE undo_operation(p_log_id NUMBER, p_result OUT VARCHAR2) IS
        v_log audit_log%ROWTYPE;
    BEGIN
        SELECT * INTO v_log FROM audit_log WHERE log_id = p_log_id;
        
        IF v_log.operation_type = 'DELETE' THEN
            p_result := 'ERROR: Отмена операции DELETE невозможна';
            RETURN;
        END IF;
        
        IF v_log.operation_type = 'INSERT' THEN
            EXECUTE IMMEDIATE 'DELETE FROM '||LOWER(v_log.entity_name)||' WHERE '||
                CASE v_log.entity_name WHEN 'CUSTOMERS' THEN 'customer_id' WHEN 'PRESCRIPTIONS' THEN 'prescription_id' ELSE 'order_id' END ||' = :1' USING v_log.record_id;
            p_result := 'OK: INSERT отменен';
        ELSIF v_log.operation_type = 'UPDATE' THEN
            p_result := 'ERROR: Отмена UPDATE пока не поддерживается';
            RETURN;
        END IF;
        
        DELETE FROM audit_log WHERE log_id = p_log_id;
        COMMIT;
    END;

    PROCEDURE get_summary_report(p_flag1 BOOLEAN DEFAULT FALSE, p_flag2 BOOLEAN DEFAULT FALSE, p_flag3 BOOLEAN DEFAULT FALSE, p_cur OUT SYS_REFCURSOR) IS
        v_ord VARCHAR2(100) := '';
    BEGIN
        IF p_flag1 THEN v_ord := v_ord || ' ORDER BY entity_name'; END IF;
        IF p_flag2 THEN v_ord := v_ord || ', operation_type'; END IF;
        IF p_flag3 THEN v_ord := v_ord || ', COUNT(*)'; END IF;
        OPEN p_cur FOR 'SELECT entity_name, operation_type, COUNT(*) FROM audit_log GROUP BY entity_name, operation_type' || v_ord;
    END;
END pkg_audit_mgmt;
/