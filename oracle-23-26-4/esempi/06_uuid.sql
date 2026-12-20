-- Esempio 6 · UUID versione 4 e versione 7 (23.26.4)
-- La versione è la prima cifra del terzo gruppo.
col v4 format a36
col v7 format a36
select raw_to_uuid(uuid(4)) v4, raw_to_uuid(uuid(7)) v7
  from dual connect by level <= 3;

create table if not exists ordini (
  id      raw(16) default uuid() primary key,
  cliente varchar2(30));
declare
  l_id raw(16);
begin
  select uuid(7) into l_id;  -- l_id := uuid(7): PLS-00201
  insert into ordini values (l_id, 'Rossi');
  insert into ordini (cliente) values ('Bianchi');
end;
/
col id format a36
col cliente format a10
select raw_to_uuid(id) id, cliente from ordini order by cliente desc;
drop table ordini purge;
