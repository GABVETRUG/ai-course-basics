set feedback on
prompt === sessione 2: la query della slide, con il dipendente 100 bloccato dalla sessione 1 ===
select employee_id
from   hr.employees
order  by employee_id
fetch  first 3 rows only
for    update skip locked;
rollback;
exit
