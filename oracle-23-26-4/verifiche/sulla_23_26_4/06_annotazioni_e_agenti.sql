set linesize 200 pagesize 100 feedback on serveroutput on long 2000
column dominio format a16
column owner_json format a20
column descrizione format a40
column owner format a20
column object_name format a20
column object_type format a12
column annotation_name format a14
column annotation_value format a40
column procedure_name format a34
-- se lo script era gia stato eseguito, toglie le annotazioni rimaste
begin
  for a in (select annotation_name, object_name, object_type from user_annotations_usage
            where (object_name, annotation_name) in (('EMPLOYEES', 'DOMINIO'), ('EMPLOYEES', 'OWNER'),
                                                     ('AGGIORNA_STIPENDI', 'DESCRIZIONE'))) loop
    utl_to_annotate_data.remove(a.annotation_name, 'HR.' || a.object_name, a.object_type);
  end loop;
end;
/
prompt === 1 Annotazioni su una tabella e su una procedura con UTL_TO_ANNOTATE_DATA ===
create or replace procedure aggiorna_stipendi is begin null; end;
/
begin
  utl_to_annotate_data.add('Dominio', 'Risorse umane', 'HR.EMPLOYEES');
  utl_to_annotate_data.add('Owner', 'Ufficio paghe', 'HR.EMPLOYEES');
  utl_to_annotate_data.add('Descrizione', 'Ricalcola gli stipendi a fine mese', 'HR.AGGIORNA_STIPENDI', 'PROCEDURE');
end;
/
select utl_to_annotate_data.get('Dominio', 'HR.EMPLOYEES') dominio,
       json_serialize(utl_to_annotate_data.get_json('Owner', 'HR.EMPLOYEES')) owner_json,
       utl_to_annotate_data.get('Descrizione', 'HR.AGGIORNA_STIPENDI', 'PROCEDURE') descrizione;
prompt === 2 La clausola SQL ANNOTATIONS non vale per le procedure (ORA-00922) ===
alter procedure aggiorna_stipendi annotations (add Nota 'prova');
prompt === 3 REPLACE e REMOVE; GET dopo REMOVE da ORA-20001 ===
exec utl_to_annotate_data.replace('Owner', 'Amministrazione', 'HR.EMPLOYEES')
select utl_to_annotate_data.get('Owner', 'HR.EMPLOYEES') owner;
exec utl_to_annotate_data.remove('Owner', 'HR.EMPLOYEES')
select utl_to_annotate_data.get('Owner', 'HR.EMPLOYEES') owner;
prompt === 4 Sono annotazioni standard: compaiono in USER_ANNOTATIONS_USAGE, con il nome in maiuscolo ===
select object_name, object_type, annotation_name, annotation_value
from   user_annotations_usage order by 1, 3;
select utl_to_annotate_data.get_version versione;
prompt === 5 DBMS_AI_AGENT valida la specifica: con '{}' ORA-50700 ===
begin
  dbms_ai_agent.create_agent('agente_prova', '{}');
exception
  when others then dbms_output.put_line(sqlcode || ' ' || substr(sqlerrm, 1, 300));
end;
/
prompt === 6 I sottoprogrammi dei package nuovi ===
select object_name, procedure_name from all_procedures
where  object_name in ('DBMS_AI_AGENT', 'DBMS_AI_GRAPHRAG', 'UTL_TO_ANNOTATE_DATA') and procedure_name is not null
order  by 1, 2;
prompt === Pulizia ===
exec utl_to_annotate_data.remove('Dominio', 'HR.EMPLOYEES')
exec utl_to_annotate_data.remove('Descrizione', 'HR.AGGIORNA_STIPENDI', 'PROCEDURE')
drop procedure aggiorna_stipendi;
exit
