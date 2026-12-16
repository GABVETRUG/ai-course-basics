-- Estrae dal dizionario gli elenchi da confrontare tra due release.
-- Va eseguito come SYSDBA dentro il container: lo lancia confronta_dizionari.sh.
set pagesize 0 linesize 400 feedback off heading off trimspool on termout off verify off
alter session set container = FREEPDB1;
spool /tmp/dizionario_package.txt
select distinct s.synonym_name
from   dba_synonyms s
join   dba_objects o on o.owner = s.table_owner and o.object_name = s.table_name
where  s.owner = 'PUBLIC' and o.object_type = 'PACKAGE'
order  by 1;
spool off
spool /tmp/dizionario_sottoprogrammi.txt
select distinct s.synonym_name || '.' || p.procedure_name
from   dba_synonyms s
join   dba_procedures p on p.owner = s.table_owner and p.object_name = s.table_name
where  s.owner = 'PUBLIC' and p.object_type = 'PACKAGE' and p.procedure_name is not null
order  by 1;
spool off
spool /tmp/dizionario_argomenti.txt
select s.synonym_name || '.' || a.object_name || '#' || nvl(a.overload, '0') || ' '
       || nvl(a.argument_name, '(return)') || ' ' || a.data_type || ' ' || a.in_out
from   dba_synonyms s
join   dba_arguments a on a.owner = s.table_owner and a.package_name = s.table_name
where  s.owner = 'PUBLIC' and a.data_level = 0
order  by 1;
spool off
spool /tmp/dizionario_viste.txt
select distinct synonym_name
from   dba_synonyms
where  owner = 'PUBLIC'
and    (synonym_name like 'USER\_%' escape '\' or synonym_name like 'ALL\_%' escape '\'
        or synonym_name like 'DBA\_%' escape '\' or synonym_name like 'V$%' or synonym_name like 'GV$%')
order  by 1;
spool off
spool /tmp/dizionario_parole_chiave.txt
select keyword || ' ' || reserved || res_type || res_attr || res_semi from v$reserved_words order by 1;
spool off
spool /tmp/dizionario_funzioni_sql.txt
select distinct name from v$sqlfn_metadata order by 1;
spool off
spool /tmp/dizionario_parametri.txt
select name from v$parameter order by 1;
spool off
exit
