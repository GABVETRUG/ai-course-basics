-- Esempio 3 · FETCH FIRST con FOR UPDATE SKIP LOCKED (23.26.4) · preparazione
drop table if exists coda purge;
create table coda
  (id number primary key, preso_da char(1));
insert into coda (id) select level
  from dual connect by level <= 20;
commit;

create or replace procedure lavora (p_chi varchar2) is
  cursor c is
    select id from coda where preso_da is null
     order by id
     fetch first 5 rows only
     for update skip locked;
begin
  for r in c loop
    update coda set preso_da = p_chi where current of c;
  end loop;
  dbms_session.sleep(5);  -- simula l'elaborazione
  commit;
end;
/
