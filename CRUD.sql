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

    FUNCTION extract_val(p_data CLOB, p_key VARCHAR2) RETURN VARCHAR2 IS
        v_start NUMBER; v_end NUMBER;
    BEGIN
        v_start := INSTR(p_data, p_key || '=');
        IF v_start = 0 THEN RETURN NULL; END IF;
        v_start := v_start + LENGTH(p_key) + 1;
        v_end := INSTR(p_data, ';', v_start);
        IF v_end = 0 THEN v_end := LENGTH(p_data) + 1; END IF;
        RETURN SUBSTR(p_data, v_start, v_end - v_start);
    END;

    PROCEDURE undo_operation(p_log_id NUMBER, p_result OUT VARCHAR2) IS
        v_log audit_log%ROWTYPE;
        -- Переменные для данных
        v1 VARCHAR2(255); v2 VARCHAR2(50); v3 VARCHAR2(255); v4 NUMBER;
        v5 NUMBER; v6 VARCHAR2(255); v7 VARCHAR2(255); v8 NUMBER; v9 NUMBER;
        v10 NUMBER; v11 VARCHAR2(50); v12 TIMESTAMP; -- Добавлена v12 для TIMESTAMP
        v_sql VARCHAR2(2000);
    BEGIN
        SELECT * INTO v_log FROM audit_log WHERE log_id = p_log_id;
        
        -- Отмена DELETE: вставляем запись обратно
        IF v_log.operation_type = 'DELETE' THEN
            IF v_log.entity_name = 'CUSTOMERS' THEN
                v1 := extract_val(v_log.old_data, 'full_name'); v2 := extract_val(v_log.old_data, 'phone');
                v3 := extract_val(v_log.old_data, 'address'); v4 := TO_NUMBER(extract_val(v_log.old_data, 'age'));
                v_sql := 'INSERT INTO customers(customer_id, full_name, phone, address, age) VALUES(:1,:2,:3,:4,:5) OVERRIDING SYSTEM VALUE';
                EXECUTE IMMEDIATE v_sql USING v_log.record_id, v1, v2, v3, v4;
            ELSIF v_log.entity_name = 'PRESCRIPTIONS' THEN
                v5 := TO_NUMBER(extract_val(v_log.old_data, 'customer_id')); v6 := extract_val(v_log.old_data, 'doctor_name');
                v7 := extract_val(v_log.old_data, 'diagnosis'); v8 := TO_NUMBER(extract_val(v_log.old_data, 'medicine_id'));
                v9 := TO_NUMBER(extract_val(v_log.old_data, 'quantity'));
                v_sql := 'INSERT INTO prescriptions(prescription_id, customer_id, doctor_name, diagnosis, medicine_id, quantity_requested) VALUES(:1,:2,:3,:4,:5,:6) OVERRIDING SYSTEM VALUE';
                EXECUTE IMMEDIATE v_sql USING v_log.record_id, v5, v6, v7, v8, v9;
            ELSIF v_log.entity_name = 'ORDERS' THEN
                v10 := TO_NUMBER(extract_val(v_log.old_data, 'prescription_id')); 
                v8 := TO_NUMBER(extract_val(v_log.old_data, 'medicine_id'));
                v11 := extract_val(v_log.old_data, 'status');
                v12 := TO_TIMESTAMP(extract_val(v_log.old_data, 'deadline'), 'YYYY-MM-DD HH24:MI:SS'); -- Извлекаем дедлайн
                
                -- Исправлено: 5 плейсхолдеров, 5 переменных в USING
                v_sql := 'INSERT INTO orders(order_id, prescription_id, medicine_id, status, pickup_deadline) VALUES(:1,:2,:3,:4,:5) OVERRIDING SYSTEM VALUE';
                EXECUTE IMMEDIATE v_sql USING v_log.record_id, v10, v8, v11, v12;
            END IF;
            p_result := 'OK: DELETE отменён, запись восстановлена';
            
        -- Отмена INSERT: удаляем созданную запись
        ELSIF v_log.operation_type = 'INSERT' THEN
            v_sql := 'DELETE FROM '||LOWER(v_log.entity_name)||' WHERE '||
                CASE v_log.entity_name WHEN 'CUSTOMERS' THEN 'customer_id' WHEN 'PRESCRIPTIONS' THEN 'prescription_id' ELSE 'order_id' END ||' = :1';
            EXECUTE IMMEDIATE v_sql USING v_log.record_id;
            p_result := 'OK: INSERT отменён, запись удалена';
            
        -- Отмена UPDATE: восстанавливаем старые значения
        ELSIF v_log.operation_type = 'UPDATE' THEN
            IF v_log.entity_name = 'CUSTOMERS' THEN
                v1 := extract_val(v_log.old_data, 'full_name'); v2 := extract_val(v_log.old_data, 'phone');
                v3 := extract_val(v_log.old_data, 'address'); v4 := TO_NUMBER(extract_val(v_log.old_data, 'age'));
                UPDATE customers SET full_name=v1, phone=v2, address=v3, age=v4 WHERE customer_id = v_log.record_id;
            ELSIF v_log.entity_name = 'PRESCRIPTIONS' THEN
                v5 := TO_NUMBER(extract_val(v_log.old_data, 'customer_id')); v6 := extract_val(v_log.old_data, 'doctor_name');
                v7 := extract_val(v_log.old_data, 'diagnosis'); v8 := TO_NUMBER(extract_val(v_log.old_data, 'medicine_id'));
                v9 := TO_NUMBER(extract_val(v_log.old_data, 'quantity'));
                UPDATE prescriptions SET customer_id=v5, doctor_name=v6, diagnosis=v7, medicine_id=v8, quantity_requested=v9 WHERE prescription_id = v_log.record_id;
            ELSIF v_log.entity_name = 'ORDERS' THEN
                v10 := TO_NUMBER(extract_val(v_log.old_data, 'prescription_id')); 
                v8 := TO_NUMBER(extract_val(v_log.old_data, 'medicine_id'));
                v11 := extract_val(v_log.old_data, 'status');
                v12 := TO_TIMESTAMP(extract_val(v_log.old_data, 'deadline'), 'YYYY-MM-DD HH24:MI:SS'); -- Извлекаем дедлайн
                UPDATE orders SET prescription_id=v10, medicine_id=v8, status=v11, pickup_deadline=v12 WHERE order_id = v_log.record_id;
            END IF;
            p_result := 'OK: UPDATE отменён, старые значения восстановлены';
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