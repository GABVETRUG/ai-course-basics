set linesize 200 pagesize 100 feedback on serveroutput on long 2000 longchunksize 2000
column object_name format a16
column name format a16
column definition format a90
column macro_name format a16
column param_name format a14
column data_type format a12
column nome format a28
prompt === 1 Le macro delle slide, ognuna terminata dal punto e virgola ===
create or replace macro formatted_name ( given varchar2, family varchar2 ) is
family || ', ' || given;
create or replace macro dept_totals ( hired_after date ) is
  select department_id, count(*) emp# from hr.employees
  where  hire_date > hired_after group by all;
create or replace macro get_3_rows ( table_name table ) is
  select * from table_name fetch first 3 rows only;
create or replace macro contains_z ( str varchar2 ) is
( str like '%z%' collate binary_ci );
select * from get_3_rows ( hr.departments )
left join dept_totals ( date '2015-01-01' ) using ( department_id );
select formatted_name ( first_name, last_name ) nome from hr.employees where contains_z ( last_name ) order by 1;
prompt === 2 Dizionario: tipo UNDEFINED in USER_OBJECTS, corpo in USER_MACROS, parametri in USER_MACRO_PARAMETERS ===
select object_name, object_type, status from user_objects
where  object_name in ('FORMATTED_NAME', 'DEPT_TOTALS', 'GET_3_ROWS', 'CONTAINS_Z') order by 1;
select name, param_count, definition from user_macros order by name;
select macro_name, param_id, param_name, data_type, is_column, is_return
from   user_macro_parameters order by macro_name, param_id;
prompt === 3 Macro nella WITH (fino alla 23.26.3: ORA-64630) ===
with recenti as (select * from dept_totals ( date '2017-01-01' ))
select * from recenti order by emp# desc, department_id;
with nomi_z as (select formatted_name(first_name, last_name) nome from hr.employees where contains_z(last_name))
select count(*) quanti from nomi_z;
prompt === 4 Errori nel corpo: il CREATE fallisce (ORA-00936, ORA-00904) e la macro non viene creata ===
create or replace macro macro_rotta is selec * from dual;
create or replace macro macro_colonna_inesistente is select colonna_che_non_esiste from dual;
select count(*) macro_create from user_objects where object_name like 'MACRO\_%' escape '\';
prompt === 5 WITH nel corpo con il parametro dentro la WITH: CREATE MACRO funziona (45) ===
create or replace macro dept_staff ( p_dept number ) is
  with d as (select employee_id, last_name from hr.employees where department_id = p_dept)
  select count(*) n from d;
select * from dept_staff(50);
prompt === 5b Stessa cosa con una funzione SQL_MACRO: ancora ORA-00904 sul parametro ===
create or replace function dept_staff_f ( p_dept number ) return varchar2 sql_macro(table) is
begin
  return q'[with d as (select employee_id, last_name from hr.employees where department_id = p_dept) select count(*) n from d]';
end;
/
select * from dept_staff_f(50);
prompt === 6 WITH FUNCTION ... SQL_MACRO usata dentro una CTE (fino alla 23.26.3: ORA-64630) ===
with function annuo ( sal number ) return varchar2 sql_macro(scalar) is begin return 'sal * 12'; end;
x as (select last_name, annuo(salary) annuo from hr.employees where employee_id in (100, 101))
select * from x
/
prompt === 7 Parametro con il nome di una colonna: con CREATE MACRO vince il parametro (107 righe su 107) ===
create or replace macro by_dept ( department_id number ) is
  select count(*) n from hr.employees where department_id = department_id;
select * from by_dept(50);
prompt === 7b Con la funzione SQL_MACRO vince la colonna (106: manca il dipendente senza reparto) ===
create or replace function by_dept_f ( department_id number ) return varchar2 sql_macro(table) is
begin
  return q'[select count(*) n from hr.employees where department_id = department_id]';
end;
/
select * from by_dept_f(50);
prompt === 7c Con i nomi qualificati il risultato giusto: 45 ===
create or replace macro by_dept ( department_id number ) is
  select count(*) n from hr.employees e where e.department_id = by_dept.department_id;
select * from by_dept(50);
prompt === 8 DROP MACRO e DROP MACRO IF EXISTS; il DROP di una macro che non esiste da ORA-04043 ===
drop macro by_dept;
select count(*) rimasti from user_objects where object_name = 'BY_DEPT';
drop macro if exists by_dept;
drop macro by_dept;
prompt === 9 Macro scalare assegnata in PL/SQL: PLS-00905; con SELECT ... INTO funziona ===
declare
  s varchar2(100);
begin
  s := formatted_name('Steven', 'King');
  dbms_output.put_line(s);
end;
/
declare
  s varchar2(100);
begin
  select formatted_name('Steven', 'King') into s;
  dbms_output.put_line('con select into: ' || s);
end;
/
prompt === Pulizia ===
drop macro if exists formatted_name;
drop macro if exists dept_totals;
drop macro if exists get_3_rows;
drop macro if exists contains_z;
drop macro if exists dept_staff;
drop function if exists dept_staff_f;
drop function if exists by_dept_f;
exit
