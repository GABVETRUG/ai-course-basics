set feedback on
prompt === coda di 20 lavori per i due worker ===
drop table if exists jobs_demo purge;
create table jobs_demo (
  job_id     number generated always as identity primary key,
  payload    varchar2(100) not null,
  stato      varchar2(10) default 'NUOVO' not null,
  creato_il  timestamp default systimestamp not null,
  preso_da   varchar2(30)
);
create index jobs_demo_coda_ix on jobs_demo (stato, creato_il);
insert into jobs_demo (payload) select 'lavoro ' || level connect by level <= 20;
commit;
exit
