-- Esempio 5 · macro scalari, anche dentro la WITH (23.26.4)
create or replace macro formatted_name
  (given varchar2, family varchar2) is
  family || ', ' || given;

-- Con le parentesi il corpo è una condizione, utilizzabile nella WHERE
create or replace macro contains_z (str varchar2) is
  (str like '%z%' collate binary_ci);

with nomi as (
  select formatted_name(first_name, last_name) nome
    from hr.employees
   where contains_z(last_name)
)
select nome from nomi order by nome;

-- In PL/SQL una macro si usa dentro un'istruzione SQL
set serveroutput on
declare n varchar2(100);
begin
  select formatted_name('Steven', 'King') into n;
  dbms_output.put_line(n);  -- King, Steven
end;
/
