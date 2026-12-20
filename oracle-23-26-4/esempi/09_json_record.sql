-- Esempio 9 · da un record al JSON e ritorno (23ai)
set serveroutput on
declare
  r hr.regions%rowtype;
begin
  select * into r from hr.regions where region_id = 10;
  dbms_output.put_line(json_serialize(json(r)));
  r := json_value(
         '{"REGION_ID":99,"REGION_NAME":"Antartide"}',
         '$' returning hr.regions%rowtype);
  dbms_output.put_line(r.region_id || ' ' || r.region_name);
end;
/
