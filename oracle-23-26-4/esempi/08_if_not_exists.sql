-- Esempio 8 · CREATE IF NOT EXISTS non sostituisce (23ai)
set serveroutput on
create procedure if not exists saluta is
begin
  dbms_output.put_line('versione 1');
end;
/
create procedure if not exists saluta is
begin
  dbms_output.put_line('versione 2');
end;
/
exec saluta
drop procedure if exists saluta;
drop procedure if exists saluta;

-- Insieme a OR REPLACE non si può: ORA-11541
create or replace procedure if not exists saluta is
begin
  null;
end;
/

-- Con una tabella: la colonna in più non arriva
create table if not exists clienti (id number);
create table if not exists clienti (id number, email varchar2(50));
select column_name from user_tab_columns where table_name = 'CLIENTI';
drop table if exists clienti purge;
