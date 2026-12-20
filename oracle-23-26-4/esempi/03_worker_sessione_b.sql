-- Esempio 3 · sessione B: lanciala un secondo dopo la sessione A
exec lavora('B')
-- quando entrambe hanno finito
col lavori format a40
select preso_da, listagg(id, ' ') within group (order by id) lavori
  from coda group by preso_da order by preso_da;
