set linesize 200 pagesize 100 feedback on serveroutput on
prompt === 1 UUID e RAW_TO_UUID chiamati direttamente da PL/SQL: ancora PLS-00201 ===
declare
  l_id raw(16);
begin
  l_id := uuid(7);
  dbms_output.put_line(raw_to_uuid(l_id));
end;
/
prompt === 2 Da PL/SQL si passa da una SELECT ... INTO ===
declare
  l_id  raw(16);
  l_txt varchar2(36);
begin
  select uuid(7), raw_to_uuid(uuid(5, 'url', 'test.com/1')) into l_id, l_txt;
  dbms_output.put_line('v7 ' || rawtohex(l_id));
  dbms_output.put_line('v5 ' || l_txt);
end;
/
prompt === 3 IS_UUID, RAW_TO_UUID e UUID_TO_RAW accettano v5 e v7 (su 23.26.3 no) ===
select is_uuid('7a6fab4a-ad8d-580d-b94d-c96326ecafd3') v5_valido,
       raw_to_uuid(hextoraw('01A0E8E0EAF77905AC36727337DF0863')) v7_testo,
       uuid_to_raw('7a6fab4a-ad8d-580d-b94d-c96326ecafd3') v5_raw;
prompt === 4 DEFAULT: uuid() funziona, uuid(7) da ancora ORA-00907 ===
create table t_default_uuid (id raw(16) default uuid() primary key, x number);
drop table t_default_uuid purge;
create table t_default_uuid7 (id raw(16) default uuid(7) primary key, x number);
prompt === 5 La query della slide ===
select uuid ( 7 ) ordered, uuid ( 5, 'url', 'test.com/' || level ) name_hash connect by level <= 5;
prompt === 6 Nello stesso millisecondo la parte casuale (rand_a) non cresce ===
select substr(rawtohex(u), 1, 12) millisecondo, substr(rawtohex(u), 14, 3) rand_a
from   (select uuid(7) u connect by level <= 5);
exit
