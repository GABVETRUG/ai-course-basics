set linesize 200 pagesize 100 feedback on
column preso_da format a10
column lavori format a30
select preso_da, listagg(job_id, ', ') within group (order by job_id) lavori, count(*) n
from   jobs_demo
where  preso_da is not null
group  by preso_da
order  by preso_da;
select count(*) ancora_nuovi from jobs_demo where stato = 'NUOVO';
drop table jobs_demo purge;
exit
