-- Esempio 7 · CASE con liste e confronti parziali (23ai)
create or replace function classe (n number)
  return varchar2 is
begin
  return case n
           when < 0 then 'negativo'
           when 1, 3, 5, 7, 9 then 'dispari'
           when between 10 and 99 then 'due cifre'
           when is null then 'nullo'
           else 'altro'
         end;
end;
/
col classe format a12
select column_value n, classe(column_value) classe
  from sys.odcinumberlist(-5, 7, 42, null, 8);

-- Solo in PL/SQL: in SQL la stessa CASE dà ORA-00936
select case 5 when < 0 then 'negativo' else 'altro' end from dual;
