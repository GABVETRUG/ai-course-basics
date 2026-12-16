set linesize 200 pagesize 100 feedback on
alter session set nls_date_format = 'DD-MON-YYYY';
column max_100 format a12
column max_24000 format a12
column max_24000_20_chars format a22
column department_name format a18
column quota format a22
column grafico format a32
column barra format a24
prompt === 1 L'esempio della slide: risultato identico ===
select salary, bar_chart ( salary ) max_100, bar_chart ( salary, 24000 ) max_24000,
       bar_chart ( salary, 24000, 0, 20, '#' ) max_24000_20_chars
from   hr.employees where salary in (24000, 17000, 9000, 6000, 4800) order by salary desc;
prompt === 2 La barra e sempre lunga quanto la larghezza (spazi in coda); NULL resta NULL ===
select v, '[' || bar_chart(v, 24000) || ']' barra, length(bar_chart(v, 24000)) lunghezza
from   (select column_value v from table(sys.odcinumberlist(-500, 0, 12000, 30000)))
order  by v;
select '[' || bar_chart(null, 24000) || ']' valore_null,
       '[' || bar_chart(15000, 20000, 10000, 10) || ']' minimo_10000,
       '[' || bar_chart(50) || ']' predefiniti;
prompt === 3 Soglie con larghezza 10: il primo ottavo compare a 0,95, gli altri a k - 0,5 ===
with g as (select (level - 1) / 2 v from dual connect by level <= 6401),
d as (select v, bar_chart(v, 24000) s from g),
e as (
  select v,
         regexp_count(s, unistr('\2588')) * 8
         + case asciistr(substr(rtrim(s), regexp_count(s, unistr('\2588')) + 1, 1))
             when '\258F' then 1 when '\258E' then 2 when '\258D' then 3 when '\258C' then 4
             when '\258B' then 5 when '\258A' then 6 when '\2589' then 7 else 0 end ottavi
  from d
),
t as (select v, ottavi, lag(ottavi) over (order by v) prec from e)
select v, ottavi, round(v / 24000 * 80, 4) ottavi_esatti
from   t where ottavi <> prec or prec is null order by v;
prompt === 4 Emulazione con RPAD e UNISTR contro BAR_CHART: 430.440 combinazioni, tutte uguali ===
with g as (select -100 + (level - 1) * 7 v from dual connect by level <= 3587),
w as (select level w from dual connect by level <= 40),
m as (select 0 mn, 24000 mx from dual union all select 3000, 24000 from dual union all select 0, 7777 from dual),
d as (select v, w, mn, mx, least(greatest((v - mn) / (mx - mn), 0), 1) * w x from g cross join w cross join m),
n as (select v, w, mn, mx, x,
             case when mod(x * 8, 8) < 0.95 then trunc(x * 8 / 8) * 8 else round(x * 8) end disegnati
      from d)
select count(*) casi,
       sum(case when bar_chart(v, mx, mn, w) =
                     rpad(replace(rpad(' ', trunc(disegnati / 8)), ' ', unistr('\2588'))
                          || substr(unistr(' \258F\258E\258D\258C\258B\258A\2589'), mod(disegnati, 8) + 1, 1), w)
                then 1 else 0 end) blocchi_uguali,
       sum(case when bar_chart(v, mx, mn, w, '#') = rpad(nvl(rpad('#', round(x), '#'), ' '), w)
                then 1 else 0 end) cancelletto_uguali
from   n;
prompt === 5 Il simbolo deve essere un solo carattere: ORA-60708 ===
select bar_chart(12000, 24000, 0, 10, 'ab') due_caratteri;
prompt === 6 Gli esempi della pagina ===
select department_name,
       round(100 * ratio_to_report(sum(salary)) over (), 1) pct,
       bar_chart ( round(100 * ratio_to_report(sum(salary)) over (), 1), 100, 0, 20 ) quota
from   hr.employees
join   hr.departments using (department_id)
group  by department_name
order  by pct desc;
select extract(year from hire_date) anno,
       count(*) n,
       bar_chart ( count(*), max(count(*)) over (), 0, 30, '#' ) grafico
from   hr.employees
group  by extract(year from hire_date)
order  by anno;
select window_start,
       count(*) n,
       bar_chart ( count(*), max(count(*)) over (), 0, 30, '#' ) grafico
from   hop ( hr.employees, columns ( hire_date ), interval '6' month, interval '2' year )
group  by window_start
order  by window_start;
prompt === 7 SESSIONS con PARTITION BY: sessioni separate per negozio ===
drop table if exists vendite_negozi purge;
create table vendite_negozi (ts timestamp, negozio varchar2(10), importo number);
insert into vendite_negozi values (timestamp '2026-10-26 08:05:00', 'Milano', 120);
insert into vendite_negozi values (timestamp '2026-10-26 08:20:00', 'Roma', 80);
insert into vendite_negozi values (timestamp '2026-10-26 08:48:00', 'Milano', 45);
insert into vendite_negozi values (timestamp '2026-10-26 09:10:00', 'Roma', 200);
insert into vendite_negozi values (timestamp '2026-10-26 09:12:00', 'Milano', 60);
insert into vendite_negozi values (timestamp '2026-10-26 09:38:00', 'Roma', 35);
commit;
column window_start format a30
column window_end format a30
select negozio, window_start, window_end, count(*) n
from   sessions ( vendite_negozi partition by negozio, columns ( ts ), interval '30' minute )
group  by all
order  by 1, 2;
drop table vendite_negozi purge;
exit
