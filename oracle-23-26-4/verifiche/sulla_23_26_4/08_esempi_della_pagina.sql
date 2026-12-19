set linesize 250 pagesize 100 feedback on
column first_name format a10
column last_name format a10
column email format a6
column phone_number format a14
column job_id format a7
column job_title format a29
column department_name format a15
column negozio format a7
column region_name format a25
column upper_name format a25
column nome format a10
column nota format a16
alter session set nls_date_format = 'DD-MON-RR';
prompt === 1 SELECT *, espressione: la query della slide (i ROWID cambiano da database a database) ===
select rowid, upper ( region_name ) upper_name, *
from   hr.regions;
prompt === 1b L'asterisco puo stare in mezzo e comparire due volte ===
select 1 prima, *, 2 dopo, * from hr.regions where region_id = 10;
prompt === 1c Funzione analitica accanto a tutte le colonne ===
select *, row_number() over (partition by department_id order by salary desc) rn
from   hr.employees
where  department_id in (20, 30)
qualify rn <= 2
order  by department_id, rn;
prompt === 1d Una pagina di risultati con il totale ===
select *, count(*) over () totale_righe
from   hr.jobs
order  by job_id
fetch  first 3 rows only;
prompt === 1e Colonne invisibili e pseudocolonne ===
drop table if exists clienti purge;
create table clienti (
  id    number,
  nome  varchar2(30),
  nota  varchar2(30) invisible
);
insert into clienti (id, nome, nota) values (1, 'ACME', 'cliente storico');
select * from clienti;
select *, nota from clienti;
select ora_rowscn, rowid, * from clienti;
drop table clienti purge;
prompt === 1f Join con USING ===
select *, e.salary * 12 stipendio_annuo
from   hr.employees e
join   hr.departments d using (department_id)
where  employee_id = 101;
prompt === 1g Nomi duplicati: stesse regole di e.* (ORA-00918, ORA-00957) ===
select salary from (select *, salary * 12 salary from hr.employees);
create table emp_copy as select *, salary * 12 salary from hr.employees;
prompt === 2 Le macro della pagina, scritte con CREATE MACRO ===
create or replace macro dept_totals ( hired_after date ) is
  select department_id, count(*) emp# from hr.employees
  where  hire_date > hired_after group by all;
create or replace macro get_3_rows ( table_name table ) is
  select * from table_name fetch first 3 rows only;
create or replace macro formatted_name ( given varchar2, family varchar2 ) is
family || ', ' || given;
create or replace macro contains_z ( str varchar2 ) is
( str like '%z%' collate binary_ci );
create or replace macro top_n ( tab table, n number ) is
  select * from tab fetch first n rows only;
create or replace macro stipendio_annuo ( sal number, comm number ) is
  sal * 12 * ( 1 + nvl ( comm, 0 ) );
create or replace macro tra ( d date, da date, a date ) is
  ( d >= da and d < a );
select * from get_3_rows ( hr.departments )
left join dept_totals ( date '2015-01-01' ) using ( department_id );
select formatted_name ( first_name, last_name ) from hr.employees
where  contains_z ( last_name )
order  by 1;
explain plan for
select formatted_name ( first_name, last_name ) from hr.employees
where  contains_z ( last_name );
select * from table(dbms_xplan.display(format => 'BASIC +PREDICATE'));
select * from top_n ( hr.jobs, 2 );
select last_name, salary, commission_pct,
       stipendio_annuo ( salary, commission_pct ) annuo
from   hr.employees
where  tra ( hire_date, date '2018-01-01', date '2019-01-01' )
order  by annuo desc
fetch  first 5 rows only;
with recenti as (
  select * from dept_totals ( date '2017-01-01' )
)
select * from recenti
order  by emp# desc, department_id;
prompt === 3 Le finestre delle slide sullo schema HR ===
alter session set nls_date_format = 'DD-MON-YYYY HH24:MI:SS';
select window_start, count (*)
from   tumble ( hr.employees, columns ( hire_date ), interval '2' year )
group  by all order by window_start;
select window_start, count (*)
from   hop ( hr.employees, columns ( hire_date ), interval '6' month, interval '2' year )
group  by all order by window_start;
select window_start, window_end, count (*)
from   cumulate ( hr.employees, columns ( hire_date ), interval '2' year, interval '10' year )
group  by all order by window_start, window_end;
select window_start, window_end, count (*)
from   sessions ( hr.employees, columns ( hire_date ), interval '2' year )
group  by all order by window_start;
prompt === 4 Le vendite di una mattina ===
alter session set nls_timestamp_format = 'DD-MON-YYYY HH24:MI';
drop table if exists vendite purge;
create table vendite (
  id      number generated always as identity primary key,
  ts      timestamp not null,
  negozio varchar2(10) not null,
  importo number(10,2) not null
);
insert into vendite (ts, negozio, importo) values
  (timestamp '2026-10-26 08:05:00', 'Milano', 120),
  (timestamp '2026-10-26 08:20:00', 'Roma',    80),
  (timestamp '2026-10-26 08:48:00', 'Milano',  45),
  (timestamp '2026-10-26 09:10:00', 'Roma',   200),
  (timestamp '2026-10-26 09:12:00', 'Milano',  60),
  (timestamp '2026-10-26 09:38:00', 'Roma',    35),
  (timestamp '2026-10-26 10:55:00', 'Milano', 150),
  (timestamp '2026-10-26 11:05:00', 'Roma',    90),
  (timestamp '2026-10-26 11:30:00', 'Milano',  75),
  (timestamp '2026-10-26 12:45:00', 'Roma',   300);
commit;
select window_start, window_end, count(*) ordini, sum(importo) totale
from   tumble ( vendite, columns ( ts ), interval '1' hour )
group  by all
order  by window_start;
select window_start, negozio, count(*) ordini, sum(importo) totale
from   tumble ( vendite, columns ( ts ), interval '1' hour )
group  by all
order  by window_start, negozio;
select window_start, window_end, count(*) ordini, sum(importo) totale
from   hop ( vendite, columns ( ts ), interval '1' hour, interval '2' hour )
group  by all
order  by window_start;
select window_start, window_end, count(*) ordini, sum(importo) progressivo
from   cumulate ( vendite, columns ( ts ), interval '1' hour, interval '1' day )
group  by all
order  by window_end;
select window_start, window_end, count(*) ordini, sum(importo) totale
from   sessions ( vendite, columns ( ts ), interval '30' minute )
group  by all
order  by window_start;
select negozio, window_start, window_end, count(*) ordini, sum(importo) totale
from   sessions ( vendite partition by negozio, columns ( ts ), interval '30' minute )
group  by all
order  by negozio, window_start;
drop table vendite purge;
prompt === Pulizia ===
drop macro if exists dept_totals;
drop macro if exists get_3_rows;
drop macro if exists formatted_name;
drop macro if exists contains_z;
drop macro if exists top_n;
drop macro if exists stipendio_annuo;
drop macro if exists tra;
exit
