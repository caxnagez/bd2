import tkinter as tk
from tkinter import ttk, messagebox
import oracledb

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
        self.root.title("Аптека")
        self.root.geometry("850x600")
        
        # Валидация
        vcmd_num = (root.register(self._val_num), '%P')
        vcmd_date = (root.register(self._val_date), '%P')
        vcmd_name = (root.register(self._val_name), '%P')
        
        self.tabs = ttk.Notebook(root)
        self.tabs.pack(fill="both", expand=True, padx=10, pady=10)
        
        self._tab_cust(vcmd_num, vcmd_date, vcmd_name)
        self._tab_presc(vcmd_num)
        self._tab_orders(vcmd_num, vcmd_date)
        self._tab_logs()
        
        self.status = tk.Label(root, text="Готово", bd=1, relief=tk.SUNKEN, anchor=tk.W)
        self.status.pack(side=tk.BOTTOM, fill=tk.X)

    # валидация
    def _val_num(self, t): return t == "" or t.isdigit()
    def _val_date(self, t): return t == "" or all(c.isdigit() or c == '.' for c in t)
    def _val_name(self, t): return t == "" or t.replace(" ", "").isalpha()

    # клиенты
    def _tab_cust(self, vnum, vdate, vname):
        f = ttk.Frame(self.tabs, padding=10)
        self.tabs.add(f, text="Клиенты")
        
        frm = ttk.Frame(f)
        frm.pack(fill="x", pady=5)
        
        ttk.Label(frm, text="ФИО:").grid(row=0, column=0)
        self.c_name = ttk.Entry(frm, width=25, validate="key", validatecommand=vname)
        self.c_name.grid(row=0, column=1)
        
        ttk.Label(frm, text="Тел:").grid(row=0, column=2)
        self.c_phone = ttk.Entry(frm, width=15, validate="key", validatecommand=vnum)
        self.c_phone.grid(row=0, column=3)
        
        ttk.Label(frm, text="Адрес:").grid(row=1, column=0)
        self.c_addr = ttk.Entry(frm, width=25)
        self.c_addr.grid(row=1, column=1)
        
        ttk.Label(frm, text="Возраст:").grid(row=1, column=2)
        self.c_age = ttk.Entry(frm, width=10, validate="key", validatecommand=vnum)
        self.c_age.grid(row=1, column=3)
        
        ttk.Button(frm, text="Добавить", command=self._add_cust).grid(row=2, column=1, pady=5)
        ttk.Button(frm, text="Изменить", command=self._upd_cust).grid(row=2, column=2, pady=5)
        ttk.Button(frm, text="Удалить", command=self._del_cust).grid(row=2, column=3, pady=5)
        
        self.c_tree = ttk.Treeview(f, columns=("ID","ФИО","Тел","Адрес","Возраст"), show="headings", height=8)
        for c in ("ID","ФИО","Тел","Адрес","Возраст"): self.c_tree.heading(c, text=c)
        self.c_tree.column("ID", width=40, anchor="center")
        self.c_tree.column("ФИО", width=200)
        self.c_tree.column("Тел", width=100)
        self.c_tree.column("Адрес", width=200)
        self.c_tree.column("Возраст", width=50, anchor="center")
        self.c_tree.pack(fill="both", expand=True)
        self.c_tree.bind("<Double-1>", lambda e: self._fill_cust())
        
        ttk.Button(f, text="Обновить", command=self._load_cust).pack(pady=5)
        self._load_cust()

    def _fill_cust(self):
        sel = self.c_tree.selection()
        if not sel: return
        v = self.c_tree.item(sel[0])['values']
        self.c_name.delete(0,tk.END); self.c_name.insert(0, v[1])
        self.c_phone.delete(0,tk.END); self.c_phone.insert(0, v[2])
        self.c_addr.delete(0,tk.END); self.c_addr.insert(0, v[3])
        self.c_age.delete(0,tk.END); self.c_age.insert(0, str(v[4]))

    def _add_cust(self):
        if not (self.c_name.get() and self.c_phone.get() and self.c_age.get()):
            return messagebox.showwarning("Внимание", "Заполните ФИО, Тел, Возраст")
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.ins_customer(:1,:2,:3,:4); END;",
                       [self.c_name.get(), self.c_phone.get(), self.c_addr.get(), int(self.c_age.get())])
            conn.commit()
            self._clear_cust(); self._load_cust()
        except Exception as e: messagebox.showerror("Ошибка", str(e))
        finally: conn.close()

    def _upd_cust(self):
        sel = self.c_tree.selection()
        if not sel: return messagebox.showwarning("Внимание", "Выберите клиента для изменения")
        # ИСПРАВЛЕНО: берём ID напрямую, НЕ перезаписывая поля формы
        cid = self.c_tree.item(sel[0])['values'][0]
        
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.upd_customer(:1,:2,:3,:4,:5); END;",
                       [cid, self.c_name.get(), self.c_phone.get(), self.c_addr.get(), int(self.c_age.get())])
            conn.commit()
            self._clear_cust(); self._load_cust()
            messagebox.showinfo("Успех", "Данные обновлены")
        except Exception as e: messagebox.showerror("Ошибка", str(e))
        finally: conn.close()

    def _del_cust(self):
        sel = self.c_tree.selection()
        if not sel: return messagebox.showwarning("Внимание", "Выберите клиента")
        cid = self.c_tree.item(sel[0])['values'][0]
        if not messagebox.askyesno("Подтверждение", "Удалить клиента?"): return
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.del_customer(:1); END;", [cid])
            conn.commit()
            self._clear_cust(); self._load_cust()
        except Exception as e: messagebox.showerror("Ошибка", str(e))
        finally: conn.close()

    def _clear_cust(self):
        self.c_name.delete(0,tk.END); self.c_phone.delete(0,tk.END)
        self.c_addr.delete(0,tk.END); self.c_age.delete(0,tk.END)

    def _load_cust(self):
        for i in self.c_tree.get_children(): self.c_tree.delete(i)
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("SELECT * FROM customers ORDER BY customer_id")
            for r in cur: self.c_tree.insert("", "end", values=r)
        finally: conn.close()

    # рецепты
    def _tab_presc(self, vnum):
        f = ttk.Frame(self.tabs, padding=10)
        self.tabs.add(f, text="Рецепты")
        
        frm = ttk.Frame(f)
        frm.pack(fill="x", pady=5)
        
        ttk.Label(frm, text="ID клиента:").grid(row=0, column=0)
        self.p_cid = ttk.Entry(frm, width=10, validate="key", validatecommand=vnum)
        self.p_cid.grid(row=0, column=1)
        
        ttk.Label(frm, text="Врач:").grid(row=0, column=2)
        self.p_doc = ttk.Entry(frm, width=20)
        self.p_doc.grid(row=0, column=3)
        
        ttk.Label(frm, text="Диагноз:").grid(row=1, column=0)
        self.p_diag = ttk.Entry(frm, width=20)
        self.p_diag.grid(row=1, column=1)
        
        ttk.Label(frm, text="ID лек:").grid(row=1, column=2)
        self.p_mid = ttk.Entry(frm, width=10, validate="key", validatecommand=vnum)
        self.p_mid.grid(row=1, column=3)
        
        ttk.Label(frm, text="Кол-во:").grid(row=2, column=0)
        self.p_qty = ttk.Entry(frm, width=10, validate="key", validatecommand=vnum)
        self.p_qty.grid(row=2, column=1)
        
        ttk.Button(frm, text="Создать", command=self._add_presc).grid(row=3, column=1, pady=5)
        ttk.Button(frm, text="Изменить", command=self._upd_presc).grid(row=3, column=2, pady=5)
        ttk.Button(frm, text="Удалить", command=self._del_presc).grid(row=3, column=3, pady=5)
        
        self.p_tree = ttk.Treeview(f, columns=("ID","CID","Врач","Диагноз","MID","Кол","Дата"), show="headings", height=8)
        for c in ("ID","CID","Врач","Диагноз","MID","Кол","Дата"): self.p_tree.heading(c, text=c)
        self.p_tree.column("ID", width=40, anchor="center")
        self.p_tree.column("CID", width=40, anchor="center")
        self.p_tree.column("Врач", width=120)
        self.p_tree.column("Диагноз", width=150)
        self.p_tree.column("MID", width=40, anchor="center")
        self.p_tree.column("Кол", width=40, anchor="center")
        self.p_tree.column("Дата", width=80, anchor="center")
        self.p_tree.pack(fill="both", expand=True)
        self.p_tree.bind("<Double-1>", lambda e: self._fill_presc())
        
        ttk.Button(f, text="Обновить", command=self._load_presc).pack(pady=5)
        self._load_presc()

    def _fill_presc(self):
        sel = self.p_tree.selection()
        if not sel: return
        v = self.p_tree.item(sel[0])['values']
        self.p_cid.delete(0,tk.END); self.p_cid.insert(0, v[1])
        self.p_doc.delete(0,tk.END); self.p_doc.insert(0, v[2])
        self.p_diag.delete(0,tk.END); self.p_diag.insert(0, v[3])
        self.p_mid.delete(0,tk.END); self.p_mid.insert(0, v[4])
        self.p_qty.delete(0,tk.END); self.p_qty.insert(0, v[5])

    def _add_presc(self):
        try:
            cid, mid, qty = int(self.p_cid.get()), int(self.p_mid.get()), int(self.p_qty.get())
        except: return messagebox.showerror("Ошибка", "ID и количество — числа")
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.ins_prescription(:1,:2,:3,:4,:5); END;",
                       [cid, self.p_doc.get(), self.p_diag.get(), mid, qty])
            conn.commit()
            self._clear_presc(); self._load_presc()
        except Exception as e: messagebox.showerror("Ошибка", str(e))
        finally: conn.close()

    def _upd_presc(self):
        sel = self.p_tree.selection()
        if not sel: return messagebox.showwarning("Внимание", "Выберите рецепт")
        pid = self.p_tree.item(sel[0])['values'][0]
        try:
            cid, mid, qty = int(self.p_cid.get()), int(self.p_mid.get()), int(self.p_qty.get())
        except: return messagebox.showerror("Ошибка", "ID и количество — числа")
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.upd_prescription(:1,:2,:3,:4,:5,:6); END;",
                       [pid, cid, self.p_doc.get(), self.p_diag.get(), mid, qty])
            conn.commit()
            self._clear_presc(); self._load_presc()
            messagebox.showinfo("Успех", "Рецепт обновлён")
        except Exception as e: messagebox.showerror("Ошибка", str(e))
        finally: conn.close()

    def _del_presc(self):
        sel = self.p_tree.selection()
        if not sel: return messagebox.showwarning("Внимание", "Выберите рецепт")
        pid = self.p_tree.item(sel[0])['values'][0]
        if not messagebox.askyesno("Подтверждение", "Удалить рецепт?"): return
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.del_prescription(:1); END;", [pid])
            conn.commit()
            self._clear_presc(); self._load_presc()
        except Exception as e: messagebox.showerror("Ошибка", str(e))
        finally: conn.close()

    def _clear_presc(self):
        for w in (self.p_cid, self.p_doc, self.p_diag, self.p_mid, self.p_qty): w.delete(0,tk.END)

    def _load_presc(self):
        for i in self.p_tree.get_children(): self.p_tree.delete(i)
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("SELECT prescription_id, customer_id, doctor_name, diagnosis, medicine_id, quantity_requested, TO_CHAR(issue_date,'DD.MM.YYYY') FROM prescriptions ORDER BY prescription_id")
            for r in cur: self.p_tree.insert("", "end", values=r)
        finally: conn.close()

    # заказы
    def _tab_orders(self, vnum, vdate):
        f = ttk.Frame(self.tabs, padding=10)
        self.tabs.add(f, text="Заказы")
        
        frm = ttk.Frame(f)
        frm.pack(fill="x", pady=5)
        
        ttk.Label(frm, text="ID рецепта:").grid(row=0, column=0)
        self.o_presc = ttk.Entry(frm, width=10, validate="key", validatecommand=vnum)
        self.o_presc.grid(row=0, column=1)
        
        ttk.Label(frm, text="ID лек:").grid(row=0, column=2)
        self.o_med = ttk.Entry(frm, width=10, validate="key", validatecommand=vnum)
        self.o_med.grid(row=0, column=3)
        
        ttk.Label(frm, text="Статус:").grid(row=1, column=0)
        self.o_stat = ttk.Combobox(frm, values=['pending_components','in_production','ready','issued'], state="readonly", width=18)
        self.o_stat.grid(row=1, column=1)
        
        ttk.Label(frm, text="Дедлайн:").grid(row=1, column=2)
        self.o_dead = ttk.Entry(frm, width=18, validate="key", validatecommand=vdate)
        self.o_dead.grid(row=1, column=3)
        ttk.Label(frm, text="(ДД.ММ.ГГГГ ЧЧ:МИ)").grid(row=2, column=3, sticky="w")
        
        ttk.Button(frm, text="Создать", command=self._add_ord).grid(row=3, column=1, pady=5)
        ttk.Button(frm, text="Изменить", command=self._upd_ord).grid(row=3, column=2, pady=5)
        ttk.Button(frm, text="Удалить", command=self._del_ord).grid(row=3, column=3, pady=5)
        
        self.o_tree = ttk.Treeview(f, columns=("ID","PID","MID","Статус","Создан","Дедлайн"), show="headings", height=8)
        for c in ("ID","PID","MID","Статус","Создан","Дедлайн"): self.o_tree.heading(c, text=c)
        self.o_tree.column("ID", width=40, anchor="center")
        self.o_tree.column("PID", width=40, anchor="center")
        self.o_tree.column("MID", width=40, anchor="center")
        self.o_tree.column("Статус", width=120)
        self.o_tree.column("Создан", width=120)
        self.o_tree.column("Дедлайн", width=120)
        self.o_tree.pack(fill="both", expand=True)
        self.o_tree.bind("<Double-1>", lambda e: self._fill_ord())
        
        ttk.Button(f, text="Обновить", command=self._load_ord).pack(pady=5)
        self._load_ord()

    def _fill_ord(self):
        sel = self.o_tree.selection()
        if not sel: return
        v = self.o_tree.item(sel[0])['values']
        self.o_presc.delete(0,tk.END); self.o_presc.insert(0, v[1])
        self.o_med.delete(0,tk.END); self.o_med.insert(0, v[2])
        self.o_stat.set(v[3])

    def _add_ord(self):
        try:
            pid, mid = int(self.o_presc.get()), int(self.o_med.get())
            stat = self.o_stat.get()
            dead = self.o_dead.get()
            if not stat: return messagebox.showwarning("Внимание", "Выберите статус")
        except: return messagebox.showerror("Ошибка", "ID — числа")
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            if dead:
                cur.execute(f"BEGIN pkg_pharmacy_ops.ins_order(:1,:2,:3, TO_TIMESTAMP('{dead}','DD.MM.YYYY HH24:MI')); END;", [pid, mid, stat])
            else:
                cur.execute("BEGIN pkg_pharmacy_ops.ins_order(:1,:2,:3, NULL); END;", [pid, mid, stat])
            conn.commit()
            self._clear_ord(); self._load_ord()
        except Exception as e: messagebox.showerror("Ошибка", str(e))
        finally: conn.close()

    def _upd_ord(self):
        sel = self.o_tree.selection()
        if not sel: return messagebox.showwarning("Внимание", "Выберите заказ")
        oid = self.o_tree.item(sel[0])['values'][0]
        try:
            pid, mid = int(self.o_presc.get()), int(self.o_med.get())
            stat = self.o_stat.get()
            if not stat: return messagebox.showwarning("Внимание", "Выберите статус")
        except: return messagebox.showerror("Ошибка", "ID — числа")
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.upd_order(:1,:2,:3,:4, NULL); END;", [oid, pid, mid, stat])
            conn.commit()
            self._clear_ord(); self._load_ord()
            messagebox.showinfo("Успех", "Заказ обновлён")
        except Exception as e: messagebox.showerror("Ошибка", str(e))
        finally: conn.close()

    def _del_ord(self):
        sel = self.o_tree.selection()
        if not sel: return messagebox.showwarning("Внимание", "Выберите заказ")
        oid = self.o_tree.item(sel[0])['values'][0]
        if not messagebox.askyesno("Подтверждение", "Удалить заказ?"): return
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("BEGIN pkg_pharmacy_ops.del_order(:1); END;", [oid])
            conn.commit()
            self._clear_ord(); self._load_ord()
        except Exception as e: messagebox.showerror("Ошибка", str(e))
        finally: conn.close()

    def _clear_ord(self):
        self.o_presc.delete(0,tk.END); self.o_med.delete(0,tk.END)
        self.o_stat.set(''); self.o_dead.delete(0,tk.END)

    def _load_ord(self):
        for i in self.o_tree.get_children(): self.o_tree.delete(i)
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            cur.execute("SELECT order_id, prescription_id, medicine_id, status, TO_CHAR(creation_time,'DD.MM.YYYY HH24:MI'), TO_CHAR(pickup_deadline,'DD.MM.YYYY HH24:MI') FROM orders ORDER BY order_id")
            for r in cur: self.o_tree.insert("", "end", values=r)
        finally: conn.close()

    # аудит
    def _tab_logs(self):
        f = ttk.Frame(self.tabs, padding=10)
        self.tabs.add(f, text="Аудит")
        
        frm = ttk.Frame(f)
        frm.pack(fill="x", pady=5)
        ttk.Label(frm, text="Фильтр:").pack(side="left")
        self.l_filt = ttk.Combobox(frm, values=["Все","INSERT","UPDATE","DELETE"], state="readonly", width=10)
        self.l_filt.current(0)
        self.l_filt.pack(side="left", padx=5)
        ttk.Button(frm, text="Применить", command=self._load_logs).pack(side="left")
        
        self.l_tree = ttk.Treeview(f, columns=("ID","Сущность","Операция","RecID","Дата"), show="headings", height=12)
        for c in ("ID","Сущность","Операция","RecID","Дата"): self.l_tree.heading(c, text=c)
        self.l_tree.column("ID", width=40, anchor="center")
        self.l_tree.column("Сущность", width=100)
        self.l_tree.column("Операция", width=70, anchor="center")
        self.l_tree.column("RecID", width=60, anchor="center")
        self.l_tree.column("Дата", width=140)
        self.l_tree.pack(fill="both", expand=True)
        
        ttk.Button(f, text="Обновить", command=self._load_logs).pack(pady=5)
        ttk.Button(f, text="Отменить операцию", command=self._undo).pack(pady=5)
        self._load_logs()

    def _load_logs(self):
        for i in self.l_tree.get_children(): self.l_tree.delete(i)
        filt = self.l_filt.get()
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            if filt == "Все":
                cur.execute("SELECT log_id, entity_name, operation_type, record_id, TO_CHAR(event_date,'DD.MM.YYYY HH24:MI:SS') FROM audit_log ORDER BY event_date DESC")
            else:
                cur.execute("SELECT log_id, entity_name, operation_type, record_id, TO_CHAR(event_date,'DD.MM.YYYY HH24:MI:SS') FROM audit_log WHERE operation_type=:1 ORDER BY event_date DESC", [filt])
            for r in cur: self.l_tree.insert("", "end", values=r)
        finally: conn.close()

    def _undo(self):
        sel = self.l_tree.selection()
        if not sel: return messagebox.showwarning("Внимание", "Выберите запись")
        
        values = self.l_tree.item(sel[0])['values']
        lid = values[0]
        op_type = values[2]
        
        if op_type == "DELETE":
            messagebox.showwarning("Невозможно отменить", 
                "Восстановление удалённых записей не поддерживается.")
            return
            
        conn = get_conn()
        if not conn: return
        try:
            cur = conn.cursor()
            res_var = cur.var(str)
            cur.execute("BEGIN pkg_audit_mgmt.undo_operation(:1, :2); END;", [lid, res_var])
            res = res_var.getvalue()
            
            if res and "ERROR" in res:
                messagebox.showwarning("Инфо", res.replace("ERROR: ",""))
            else:
                messagebox.showinfo("Успех", res or "Операция отменена")
                self._load_logs()
                self._load_cust()
                self._load_presc()
                self._load_ord()
        except oracledb.DatabaseError as e:
            if "ORA-01403" in str(e):
                messagebox.showwarning("Инфо", "Запись уже отменена или удалена")
                self._load_logs()
            else:
                messagebox.showerror("Ошибка", str(e))
        finally:
            conn.close()

if __name__ == "__main__":
    PharmacyGUI(tk.Tk()).root.mainloop()