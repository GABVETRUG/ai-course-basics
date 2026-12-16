set serveroutput on feedback off
declare
  cursor c_lotto is
    select job_id from jobs_demo
    where  stato = 'NUOVO'
    order  by creato_il, job_id
    fetch  first 5 rows only
    for    update skip locked;
  l_ids varchar2(200);
begin
  for j in c_lotto loop
    l_ids := l_ids || j.job_id || ' ';
    update jobs_demo set stato = 'FATTO', preso_da = 'worker A' where job_id = j.job_id;
  end loop;
  dbms_output.put_line('worker A ha preso: ' || l_ids);
  -- tiene i lock per 6 secondi, mentre parte il worker B
  dbms_session.sleep(6);
  commit;
end;
/
exit
