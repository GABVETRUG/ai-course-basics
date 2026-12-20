-- Esempio 2 · WAIT nelle DML (23.26.2) · sessione 1
-- Blocca il dipendente 110 (reparto 100) per 6 secondi, poi annulla.
update hr.employees set salary = salary where employee_id = 110;
exec dbms_session.sleep(6)
rollback;
