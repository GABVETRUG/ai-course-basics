set feedback on
prompt === sessione 1: blocca i dipendenti 100 e 101 per 25 secondi ===
update hr.employees set salary = salary where employee_id in (100, 101);
exec dbms_session.sleep(25)
rollback;
exit
