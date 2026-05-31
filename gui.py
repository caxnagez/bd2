import tkinter as tk
from tkinter import ttk, messagebox
import oracledb

# Настройки подключения
DB_USER = "caxnagez"
DB_PASS = "123321123"
DB_DSN = "localhost:1521/XEPDB1"

def get_conn():
    try:
        return oracledb.connect(user=DB_USER, password=DB_PASS, dsn=DB_DSN)
    except Exception as e:
        messagebox.showerror("Ошибка БД", str(e))
        return None

class PharmacyGUI:
    def __init__(self, root):
        self.root = root
        self.root.title("Аптечная система")
        self.root.geometry("900x650")
        
        # Валидация
        vcmd = (self.root.register(self._validate_int), '%P')
        vcmd_phone = (self.root.register(self._validate_phone), '%P')
        vcmd_name = (self.root.register(self._validate_name), '%P')
        
        self.status = tk.Label(root, text="Не подключено", bd=1, relief=tk.SUNKEN, anchor=tk.W)
        self.status.pack(side=tk.BOTTOM, fill=tk.X)
        
        self.tabs = ttk.Notebook(root)
        self.tabs.pack(fill="both", expand=True, padx=10, pady=10)
        
        self._tab_customers(vcmd, vcmd_phone, vcmd_name)
        self._tab_prescriptions(vcmd)
        self._tab_orders()
        self._tab_logs()
        
        self._check_connection()

    def _validate_int(self, new_text):
        return new_text.isdigit() or new_text == ""

    def _validate_phone(self, new_text):
        if new_text == "": return True
        return new_text.isdigit() and len(new_text) <= 12

    def _validate_name(self, new_text):
        return new_text.isalpha() or new_text.isspace() or new_text == "" or \
               (new_text[-1].isalpha() and new_text[:-1].replace(" ", "").isalpha())

    def _check_connection(self):
        conn = get_conn()
        if conn:
            self.status.config(text=f"Подключено: {DB_USER}", fg="green")
            conn.close()
        else:
            self.status.config(text="Ошибка подключения", fg="red")

    def _tab_customers(self, vcmd, vcmd_phone, vcmd_name):
        f = ttk.Frame(self.tabs, padding=10)
        self.tabs.add(f, text="Клиенты")
        
        input_frame = ttk.LabelFrame(f, text="Добавить клиента", padding=10)
        input_frame.pack(fill="x", pady=5)
        
        ttk.Label(input_frame, text="ФИО:").grid(row=0, column=0, sticky="w", pady=5, padx=5)
        self.c_name = ttk.Entry(input_frame, width=30)
        self.c_name.config(validate="key", validatecommand=vcmd_name)
        self.c_name.grid(row=0, column=1, pady=5, padx=5)
        
        ttk.Label(input_frame, text="Телефон:").grid(row=0, column=2, sticky="w", pady=5, padx=5)
        self.c_phone = ttk.Entry(input_frame, width=15)
        self.c_phone.config(validate="key", validatecommand=vcmd_phone)
        self.c_phone.grid(row=0, column=3, pady=5, padx=5)
        
        ttk.Label(input_frame, text="Адрес:").grid(row=1, column=0, sticky="w", pady=5, padx=5)
        self.c_addr = ttk.Entry(input_frame, width=30)
        self.c_addr.grid(row=1, column=1, pady=5, padx=5)
        
        ttk.Label(input_frame, text="Возраст:").grid(row=1, column=2, sticky="w", pady=5, padx=5)
        self.c_age = ttk.Entry(input_frame, width=10)
        self.c_age.config(validate="key", validatecommand=vcmd)
        self.c_age.grid(row=1, column=3, pady=5, padx=5)
        
        ttk.Button(input_frame, text="Добавить", command=self._add_cust).grid(row=2, column=1, pady=10)
        
        table_frame = ttk.LabelFrame(f, text="Список клиентов", padding=10)
        table_frame.pack(fill="both", expand=True, pady=5)
        
        cols = ("ID", "ФИО", "Телефон", "Адрес", "Возраст")
        self.cust_tree = ttk.Treeview(table_frame, columns=cols, show="headings", height=8)
        for c in cols:
            self.cust_tree.heading(c, text=c)
        self.cust_tree.column("ID", width=50, anchor="center")
        self.cust_tree.column("ФИО", width=200)
        self.cust_tree.column("Телефон", width=120)
        self.cust_tree.column("Адрес", width=250)
        self.cust_tree.column("Возраст", width=60, anchor="center")
        
        scrollbar = ttk.Scrollbar(table_frame, orient="vertical", command=self.cust_tree.yview)
        self.cust_tree.configure(yscrollcommand=scrollbar.set)
        self.cust_tree.pack(side="left", fill="both", expand=True)
        scrollbar.pack(side="right", fill="y")
        
        ttk.Button(table_frame, text="Обновить", command=self._load_customers).pack(pady=5)
        self._load_customers()

    def _tab_prescriptions(self, vcmd):
        f = ttk.Frame(self.tabs, padding=10)
        self.tabs.add(f, text="Рецепты")
        
        input_frame = ttk.LabelFrame(f, text="Создать рецепт", padding=10)
        input_frame.pack(fill="x", pady=5)
        
        ttk.Label(input_frame, text="ID клиента:").grid(row=0, column=0, sticky="w", pady=5, padx=5)
        self.p_cid = ttk.Entry(input_frame, width=15)
        self.p_cid.config(validate="key", validatecommand=vcmd)
        self.p_cid.grid(row=0, column=1, pady=5, padx=5)
        
        ttk.Label(input_frame, text="Врач:").grid(row=0, column=2, sticky="w", pady=5, padx=5)
        self.p_doc = ttk.Entry(input_frame, width=25)
        self.p_doc.grid(row=0, column=3, pady=5, padx=5)
        
        ttk.Label(input_frame, text="Диагноз:").grid(row=1, column=0, sticky="w", pady=5, padx=5)
        self.p_diag = ttk.Entry(input_frame, width=25)
        self.p_diag.grid(row=1, column=1, pady=5, padx=5)
        
        ttk.Label(input_frame, text="ID лекарства:").grid(row=1, column=2, sticky="w", pady=5, padx=5)
        self.p_mid = ttk.Entry(input_frame, width=15)
        self.p_mid.config(validate="key", validatecommand=vcmd)
        self.p_mid.grid(row=1, column=3, pady=5, padx=5)
        
        ttk.Label(input_frame, text="Количество:").grid(row=2, column=0, sticky="w", pady=5, padx=5)
        self.p_qty = ttk.Entry(input_frame, width=15)
        self.p_qty.config(validate="key", validatecommand=vcmd)
        self.p_qty.grid(row=2, column=1, pady=5, padx=5)
        
        ttk.Button(input_frame, text="Создать", command=self._add_presc).grid(row=2, column=2, pady=10)
        
        table_frame = ttk.LabelFrame(f, text="Рецепты", padding=10)
        table_frame.pack(fill="both", expand=True, pady=5)
        
        cols = ("ID", "ID клиента", "Врач", "Диагноз", "ID лек.", "Кол-во", "Дата")
        self.presc_tree = ttk.Treeview(table_frame, columns=cols, show="headings", height=8)
        for c in cols:
            self.presc_tree.heading(c, text=c)
        self.presc_tree.column("ID", width=50, anchor="center")
        self.presc_tree.column("ID клиента", width=80, anchor="center")
        self.presc_tree.column("Врач", width=150)
        self.presc_tree.column("Диагноз", width=150)
        self.presc_tree.column("ID лек.", width=70, anchor="center")
        self.presc_tree.column("Кол-во", width=70, anchor="center")
        self.presc_tree.column("Дата", width=120)
        
        self.presc_tree.pack(fill="both", expand=True)
        ttk.Button(table_frame, text="Обновить", command=self._load_prescriptions).pack(pady=5)
        self._load_prescriptions()

    def _tab_orders(self):
        f = ttk.Frame(self.tabs, padding=10)
        self.tabs.add(f, text="Заказы")
        
        table_frame = ttk.LabelFrame(f, text="Заказы", padding=10)
        table_frame.pack(fill="both", expand=True, pady=5)
        
        cols = ("ID", "ID рецепта", "ID лек.", "Статус", "Создан", "Дедлайн")
        self.order_tree = ttk.Treeview(table_frame, columns=cols, show="headings", height=12)
        for c in cols:
            self.order_tree.heading(c, text=c)
        self.order_tree.column("ID", width=50, anchor="center")
        self.order_tree.column("ID рецепта", width=80, anchor="center")
        self.order_tree.column("ID лек.", width=70, anchor="center")
        self.order_tree.column("Статус", width=120)
        self.order_tree.column("Создан", width=140)
        self.order_tree.column("Дедлайн", width=140)
        
        self.order_tree.pack(fill="both", expand=True)
        ttk.Button(table_frame, text="Обновить", command=self._load_orders).pack(pady=5)
        self._load_orders()

    def _tab_logs(self):
        f = ttk.Frame(self.tabs, padding=10)
        self.tabs.add(f, text="Журнал аудита")
        
        filter_frame = ttk.LabelFrame(f, text="Фильтры", padding=10)
        filter_frame.pack(fill="x", pady=5)
        
        ttk.Label(filter_frame, text="Операция:").pack(side="left", padx=5)
        self.log_filter = ttk.Combobox(filter_frame, values=["Все", "INSERT", "UPDATE", "DELETE"], state="readonly", width=10)
        self.log_filter.current(0)
        self.log_filter.pack(side="left", padx=5)
        
        ttk.Button(filter_frame, text="Применить", command=self._load_logs).pack(side="left", padx=10)
        
        cols = ("ID", "Сущность", "Операция", "ID записи", "Дата/время")
        self.log_tree = ttk.Treeview(f, columns=cols, show="headings", height=15)
        for c in cols:
            self.log_tree.heading(c, text=c)
        self.log_tree.column("ID", width=50, anchor="center")
        self.log_tree.column("Сущность", width=120)
        self.log_tree.column("Операция", width=80, anchor="center")
        self.log_tree.column("ID записи", width=80, anchor="center")
        self.log_tree.column("Дата/время", width=160)
        
        self.log_tree.pack(fill="both", expand=True, pady=5)
        
        btns = ttk.Frame(f)
        btns.pack(fill="x")
        ttk.Button(btns, text="Обновить", command=self._load_logs).pack(side="left", padx=5)
        ttk.Button(btns, text="Отменить операцию", command=self._undo_log).pack(side="left", padx=5)
        
        self._load_logs()

    def _load_customers(self):
        for i in self.cust_tree.get_children(): self.cust_tree.delete(i)
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("SELECT customer_id, full_name, phone, address, age FROM customers ORDER BY customer_id")
            for r in cur: self.cust_tree.insert("", "end", values=r)
        except Exception as e:
            messagebox.showerror("Ошибка", str(e))
        finally:
            conn.close()

    def _load_prescriptions(self):
        for i in self.presc_tree.get_children(): self.presc_tree.delete(i)
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("""
                SELECT prescription_id, customer_id, doctor_name, diagnosis, medicine_id, quantity_requested,
                       TO_CHAR(issue_date, 'DD.MM.YYYY') FROM prescriptions ORDER BY prescription_id
            """)
            for r in cur: self.presc_tree.insert("", "end", values=r)
        except Exception as e:
            messagebox.showerror("Ошибка", str(e))
        finally:
            conn.close()

    def _load_orders(self):
        for i in self.order_tree.get_children(): self.order_tree.delete(i)
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("""
                SELECT order_id, prescription_id, medicine_id, status,
                       TO_CHAR(creation_time, 'DD.MM.YYYY HH24:MI'),
                       TO_CHAR(pickup_deadline, 'DD.MM.YYYY HH24:MI')
                FROM orders ORDER BY order_id
            """)
            for r in cur: self.order_tree.insert("", "end", values=r)
        except Exception as e:
            messagebox.showerror("Ошибка", str(e))
        finally:
            conn.close()

    def _load_logs(self):
        for i in self.log_tree.get_children(): self.log_tree.delete(i)
        filter_val = self.log_filter.get()
        
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            if filter_val == "Все":
                sql = """
                    SELECT log_id, entity_name, operation_type, record_id,
                           TO_CHAR(event_date, 'DD.MM.YYYY HH24:MI:SS')
                    FROM audit_log ORDER BY event_date DESC
                """
                cur.execute(sql)
            else:
                sql = """
                    SELECT log_id, entity_name, operation_type, record_id,
                           TO_CHAR(event_date, 'DD.MM.YYYY HH24:MI:SS')
                    FROM audit_log WHERE operation_type = :1 ORDER BY event_date DESC
                """
                cur.execute(sql, [filter_val])
            
            for r in cur: self.log_tree.insert("", "end", values=r)
        except Exception as e:
            messagebox.showerror("Ошибка", str(e))
        finally:
            conn.close()

    def _add_cust(self):
        if not self.c_name.get() or not self.c_age.get() or not self.c_phone.get():
            messagebox.showwarning("Внимание", "Заполните ФИО, Телефон и Возраст")
            return
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.ins_customer(:1, :2, :3, :4); END;",
                        [self.c_name.get(), self.c_phone.get(), self.c_addr.get(), int(self.c_age.get())])
            conn.commit()
            messagebox.showinfo("Успех", "Клиент добавлен")
            self.c_name.delete(0, tk.END)
            self.c_phone.delete(0, tk.END)
            self.c_addr.delete(0, tk.END)
            self.c_age.delete(0, tk.END)
            self._load_customers()
        except Exception as e:
            messagebox.showerror("Ошибка", str(e))
        finally:
            conn.close()

    def _add_presc(self):
        try:
            cid = int(self.p_cid.get())
            mid = int(self.p_mid.get())
            qty = int(self.p_qty.get())
        except ValueError:
            messagebox.showerror("Ошибка", "ID и количество должны быть числами")
            return
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.ins_prescription(:1, :2, :3, :4, :5); END;",
                        [cid, self.p_doc.get(), self.p_diag.get(), mid, qty])
            conn.commit()
            messagebox.showinfo("Успех", "Рецепт создан")
            self._load_prescriptions()
        except Exception as e:
            messagebox.showerror("Ошибка", str(e))
        finally:
            conn.close()

    def _undo_log(self):
        sel = self.log_tree.selection()
        if not sel:
            messagebox.showwarning("Внимание", "Выберите запись")
            return
        lid = self.log_tree.item(sel[0])["values"][0]
        
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            result_var = cur.var(str)
            cur.callproc("pkg_audit_mgmt.undo_operation", [lid, result_var])
            result = result_var.getvalue()
            
            if result and "ERROR" in result:
                messagebox.showwarning("Информация", result.replace("ERROR: ", ""))
            else:
                messagebox.showinfo("Успех", result if result else "Операция отменена")
                self._load_logs()
                self._load_customers()
                self._load_prescriptions()
        except Exception as e:
            messagebox.showerror("Ошибка", str(e))
        finally:
            conn.close()

if __name__ == "__main__":
    PharmacyGUI(tk.Tk()).root.mainloop()