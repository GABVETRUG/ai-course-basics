-- Esempio 2 · WAIT nelle DML (23.26.2) · sessione 2
-- Lanciala un secondo dopo la sessione 1: aumento del 5% al reparto 100,
-- aspettando al massimo 3 secondi per tentativo.
set serveroutput on timing on
declare
  occupata exception; pragma exception_init(occupata, -54);
begin
  for i in 1 .. 3 loop
    begin
      update hr.employees set salary = salary * 1.05
       where department_id = 100 wait 3;
      dbms_output.put_line(sql%rowcount || ' righe aggiornate');
      exit;
    exception when occupata then
      dbms_output.put_line('tentativo ' || i || ': ORA-00054');
    end;
  end loop;
end;
/
set timing off
rollback;
