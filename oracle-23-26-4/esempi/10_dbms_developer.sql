-- Esempio 10 · DBMS_DEVELOPER e VECTOR in PL/SQL (23ai)
set serveroutput on
-- Le colonne di una tabella lette dai metadati JSON
declare
  md json := dbms_developer.get_metadata(
    name => 'DEPARTMENTS', schema => 'HR', level => 'BASIC');
begin
  for c in (select * from json_table(md,
              '$.objectInfo.columns[*]' columns (
                nome path '$.name',
                tipo path '$.dataType.type',
                obbl path '$.notNull'))) loop
    dbms_output.put_line(
      rpad(c.nome, 16) || rpad(c.tipo, 10) || c.obbl);
  end loop;
end;
/
-- Distanze tra due vettori
declare
  v1 vector := to_vector('[1, 2, 3]');
  v2 vector := to_vector('[2, 2, 3]');
begin
  dbms_output.put_line('euclidea: '
    || to_char(vector_distance(v1, v2, euclidean), 'fm0.0000'));
  dbms_output.put_line('coseno:   '
    || to_char(vector_distance(v1, v2, cosine), 'fm0.0000'));
end;
/
