set linesize 200 pagesize 100 feedback on serveroutput on timing on
create or replace function is_locked ( p_id number ) return varchar2 is
  pragma autonomous_transaction;
  l number;
begin
  select employee_id into l from hr.employees where employee_id = p_id for update nowait;
  rollback;
  return 'libera';
exception
  when others then
    rollback;
    return case when sqlcode = -54 then 'BLOCCATA' else sqlerrm end;
end;
/
prompt === 1 FETCH FIRST 3 con SKIP LOCKED: 100 e 101 sono della sessione 1, arrivano 102, 103 e 104 ===
select employee_id from hr.employees order by employee_id fetch first 3 rows only for update skip locked;
exec dbms_output.put_line('102 ' || is_locked(102) || ' | 104 ' || is_locked(104) || ' | 105 ' || is_locked(105) || ' | 150 ' || is_locked(150))
rollback;
prompt === 2 La stessa query in un cursore FOR di PL/SQL ===
declare
  cursor c is
    select employee_id from hr.employees
    order  by employee_id
    fetch  first 3 rows only
    for    update skip locked;
begin
  for r in c loop
    dbms_output.put_line('preso ' || r.employee_id);
  end loop;
  dbms_output.put_line('105 ' || is_locked(105));
  rollback;
end;
/
prompt === 3 NOWAIT: ORA-00054 subito ===
select employee_id from hr.employees order by employee_id fetch first 3 rows only for update nowait;
prompt === 4 WAIT 2: ORA-00054 dopo 2 secondi ===
select employee_id from hr.employees order by employee_id fetch first 3 rows only for update wait 2;
prompt === 5 PARTITION BY: funziona con FOR UPDATE, ORA-01786 con SKIP LOCKED ===
select department_id, employee_id from hr.employees where department_id in (50, 60)
order by department_id, employee_id fetch first 2 partition by department_id, 1 rows only for update;
rollback;
select department_id, employee_id from hr.employees where department_id in (50, 60)
order by department_id, employee_id fetch first 2 partition by department_id, 1 rows only for update skip locked;
prompt === 6 OFFSET, PERCENT e WITH TIES: ORA-01786 con FOR UPDATE, con o senza SKIP LOCKED ===
select employee_id from hr.employees order by employee_id offset 1 rows fetch next 3 rows only for update;
select employee_id from hr.employees order by employee_id fetch first 3 percent rows only for update;
select employee_id, salary from hr.employees order by salary desc fetch first 2 rows with ties for update;
select employee_id from hr.employees order by employee_id offset 1 rows fetch next 3 rows only for update skip locked;
select employee_id from hr.employees order by employee_id fetch first 3 percent rows only for update skip locked;
select employee_id, salary from hr.employees order by salary desc fetch first 2 rows with ties for update skip locked;
prompt === 7 WHERE CURRENT OF nel cursore ===
declare
  cursor c is
    select employee_id from hr.employees where department_id = 60
    order by employee_id fetch first 2 rows only for update skip locked;
begin
  for r in c loop
    update hr.employees set salary = salary where current of c;
    dbms_output.put_line('aggiornato ' || r.employee_id);
  end loop;
  rollback;
end;
/
drop function is_locked;
exit
