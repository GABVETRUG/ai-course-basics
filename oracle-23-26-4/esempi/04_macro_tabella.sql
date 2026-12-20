-- Esempio 4 · CREATE MACRO di tabella (23.26.4)
-- Una vista con parametri...
create or replace macro dept_totals (hired_after date) is
  select department_id, count(*) emp#
    from hr.employees
   where hire_date > hired_after
   group by department_id;

-- ...e una vista polimorfica: la tabella è un parametro
create or replace macro get_3_rows (table_name table) is
  select * from table_name
   order by 1 fetch first 3 rows only;

select department_id, department_name, emp#
  from get_3_rows(hr.departments)
  left join dept_totals(date '2015-01-01')
       using (department_id)
 order by department_id;

-- Le macro nel dizionario
col name format a15
select name, param_count from user_macros
 where name in ('DEPT_TOTALS', 'GET_3_ROWS') order by name;
