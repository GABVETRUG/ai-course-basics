# Novità PL/SQL in Oracle AI Database 26ai, fino alla 23.26.4

Nella 23.26.4 il linguaggio PL/SQL non cambia: le note ufficiali consultate a fine ottobre 2026 non elencano
modifiche alla PL/SQL Language Reference per questa release update. Le novità che toccano chi scrive PL/SQL sono
quelle SQL della 23.26.4; le novità del linguaggio sono arrivate con le release update 23.26.x precedenti e con la 23ai.

Gli esempi marcati **verificato** sono stati eseguiti con lo schema HR su Oracle AI Database 26ai Free 23.26.3
(script in `verifiche/plsql/`) e, per le novità della 23.26.4, su Free 23.26.4 (script in `verifiche/sulla_23_26_4/`).
Lo stesso contenuto, in forma di presentazione, è nelle slide `slide-novita-plsql/`.

## Cosa porta la 23.26.4 a chi scrive PL/SQL

- **`CREATE MACRO`**: per una SQL macro non serve più una funzione PL/SQL che restituisce il testo SQL in una
  stringa. La documentazione (Database Reference, modifiche della 23.26.4) aggiunge le viste `ALL_MACRO_PARAMETERS`,
  `DBA_MACRO_PARAMETERS` e `USER_MACRO_PARAMETERS`; su 23.26.3 `USER_MACRO_PARAMETERS` non esiste (ORA-00942).
  Verificato sulla 23.26.4:
  - il corpo viene controllato al `CREATE`: ORA-00936 per un errore di sintassi, ORA-00904 per una colonna che non
    esiste, e la macro non viene creata (con la funzione l'errore emergeva solo all'uso, ORA-64626);
  - in `USER_OBJECTS` le macro hanno `OBJECT_TYPE = 'UNDEFINED'`; il corpo è in `USER_MACROS.DEFINITION`, i
    parametri in `USER_MACRO_PARAMETERS`;
  - `DROP MACRO` e `DROP MACRO IF EXISTS` funzionano; il `DROP` di una macro che non esiste dà ORA-04043;
  - una macro scalare non si assegna in PL/SQL (PLS-00905): si usa dentro una `SELECT … INTO`;
  - un parametro con lo stesso nome di una colonna la nasconde: `where department_id = department_id` conta 107
    righe su 107, mentre con la funzione `SQL_MACRO` ne contava 106. Con i nomi qualificati,
    `e.department_id = by_dept.department_id`, il risultato è quello giusto, 45.
- **Macro nella clausola `WITH`**: fino alla 23.26.3 una macro chiamata dentro una CTE dava ORA-64630; sulla 23.26.4
  funziona (verificato), anche con una funzione `WITH FUNCTION … SQL_MACRO`. Dettagli e casi limite nelle slide
  `slide-macro-with/`.
- **`FETCH FIRST … FOR UPDATE SKIP LOCKED`**: il cursore di un processo che preleva lavori da una tabella diventa una
  sola query.

  ```sql
  declare
    cursor c_lotto is
      select job_id, payload
      from   jobs
      where  stato = 'NUOVO'
      order  by creato_il, job_id
      fetch  first 5 rows only
      for    update skip locked;
  begin
    for j in c_lotto loop
      update jobs set stato = 'FATTO', finito_il = systimestamp where job_id = j.job_id;
    end loop;
    commit;
  end;
  /
  ```

  Fino alla 23.26.3 la stessa query dava ORA-02014 e serviva un cursore `FOR UPDATE SKIP LOCKED` letto con
  `BULK COLLECT … LIMIT` (verificato: con `SKIP LOCKED` il lock avviene al `FETCH`, quindi si bloccano solo le righe
  lette).

  Verificato sulla 23.26.4: due worker lanciati insieme su una coda di 20 lavori hanno preso i lavori 1–5 e 6–10,
  perché le righe bloccate da un altro worker non contano nel limite. `NOWAIT` e `WAIT n` danno ORA-00054,
  `WHERE CURRENT OF` funziona. `OFFSET`, `PERCENT` e `WITH TIES` non sono ammessi con `FOR UPDATE` (ORA-01786);
  `FETCH FIRST … PARTITION BY` funziona con `FOR UPDATE` ma non con `SKIP LOCKED`.
- **`UUID(7)` e `UUID(5, …)`**: `UUID` e `RAW_TO_UUID` non si possono chiamare come funzioni PL/SQL (PLS-00201,
  verificato su 23.26.3 e ancora sulla 23.26.4). Si usano dentro un'istruzione SQL:

  ```sql
  select raw_to_uuid(uuid(7)) into l_id;
  ```

  Sulla 23.26.4 `IS_UUID`, `RAW_TO_UUID` e `UUID_TO_RAW` accettano anche v5 e v7; `DEFAULT uuid(7)` su una colonna
  dà ancora ORA-00907, mentre `DEFAULT uuid()` funziona.
- **`DBMS_AI_AGENT`** (nuovo): agenti AI descritti da una specifica JSON e salvati nel database: `create_agent`,
  `execute_agent` ed `execute_immediate` (restituiscono un CLOB, con una variante che restituisce anche la traccia
  dell'esecuzione), `describe_agent`, `list_agents`, `delete_agent`; viste `USER_AI_AGENTS` e `V$AGENT_EXEC_STAT`. La
  specifica viene validata: con `'{}'` `create_agent` dà ORA-50700. Non eseguito oltre: serve un LLM configurato.
- **`DBMS_AI_GRAPHRAG`** (nuovo): un knowledge graph costruito dalla colonna di testo di una tabella
  (`create_knowledge_graph`, con `dml_maintenance` per seguire le modifiche alla tabella) e interrogato con ricerca
  `VECTOR`, `GRAPH` o `HYBRID` (`query_knowledge_graph`, che con `generate_answer => true` restituisce anche la
  risposta). Non eseguito: servono un modello di embedding e un LLM.
- **`UTL_TO_ANNOTATE_DATA`** (nuovo): annotazioni gestite da PL/SQL, anche su procedure, funzioni e package, dove la
  clausola SQL `ANNOTATIONS` non arriva (`alter procedure … annotations` dà ORA-00922). Verificato:

  ```sql
  begin
    utl_to_annotate_data.add('Descrizione', 'Ricalcola gli stipendi a fine mese',
                             'HR.AGGIORNA_STIPENDI', 'PROCEDURE');
  end;
  /
  select utl_to_annotate_data.get('Descrizione', 'HR.AGGIORNA_STIPENDI', 'PROCEDURE');
  ```

  Sono annotazioni standard: compaiono in `USER_ANNOTATIONS_USAGE` con il nome in maiuscolo (`DESCRIZIONE`).
  `replace` cambia il valore, `remove` lo toglie, e una `get` su un'annotazione che non c'è più dà ORA-20001.
- **Altre API nuove**, trovate confrontando i dizionari di Free 23.26.3 e 23.26.4 e non eseguite: in
  `DBMS_EXT_TABLE_CACHE` le procedure `*_LAST_N_DAYS` e `BACKGROUND_LOAD`; in `DBMS_ADDM` le regole (`REGISTER_RULE`,
  `ENABLE_RULE`, `ANALYZE_RULE`), con il nuovo package `DBMS_ADDM_UTIL`; `DBMS_VECTOR.UTL_TO_GENERATE_TEXTS`;
  `DBMS_MVIEW.GET_EXTTAB_DELTA`; `DBMS_WORKLOAD_REPOSITORY.IS_REMOTE_AWR_ENABLED` e `REBUILD_STORAGE`. Sono stati tolti
  `DBMS_TG_DBG` e `DBMS_ROUTER_ADMIN.ADD_MAP_ENTRY`/`REMOVE_MAP_ENTRY`. Il confronto si rifà con
  `verifiche/sulla_23_26_4/confronta_dizionari.sh`.

## Novità delle release update 23.26.x

### `RESETTABLE` (23.26.0)

Evita l'errore ORA-04068 quando un package viene ricompilato mentre altre sessioni lo stanno usando, tipico durante un
rilascio o l'applicazione di una patch.

```sql
create or replace package pkg_contatore resettable is
  contatore number := 0;
  procedure incrementa;
end;
/
create or replace package body pkg_contatore resettable is
  procedure incrementa is
  begin
    contatore := contatore + 1;
    dbms_output.put_line('contatore = ' || contatore);
  end;
end;
/
```

Verificato con due sessioni: la sessione B chiama il package due volte, la sessione A ricompila il package body, la
sessione B lo richiama.

| Caso | Dopo la ricompilazione |
| --- | --- |
| Package senza `RESETTABLE`, variabile nella specifica, ricompilato il body | ORA-04068, ORA-04061, ORA-04065. La sessione perde le variabili di **tutti** i package, compreso `DBMS_OUTPUT`: l'output non compare più finché non si rilancia `set serveroutput on`. La chiamata successiva riparte da 1. |
| `RESETTABLE`, variabile nella specifica, ricompilato solo il body | Nessun errore, gira il nuovo body e il contatore continua: 3, 4. |
| `RESETTABLE`, variabile nel body, ricompilato il body | Nessun errore, il contatore riparte da 1. |
| `RESETTABLE`, variabile nella specifica, ricompilata la specifica | Nessun errore, il contatore riparte da 1. |

I valori delle variabili si perdono comunque quando l'unità che li contiene viene ricompilata: `RESETTABLE` è adatto a
package con dati ricostruibili, come cache e contatori.

Sulla 23.26.4 basta un `alter package … compile body` per provocare ORA-04068 nelle altre sessioni. L'ordine delle
chiamate conta: se dopo la ricompilazione la prima chiamata va a un package senza `RESETTABLE`, l'errore scarta lo
stato di tutti i package della sessione, anche di quelli `RESETTABLE`, che ripartono da 1. Nella stessa sessione che
ricompila, invece, ORA-04068 non compare: senza `RESETTABLE` il contatore riparte da 1 senza errori.

Script: `verifiche/plsql/resettable/`; esempio completo con due sessioni: `esempi/01_resettable_*.sql`.

### `WAIT` e `NOWAIT` nelle DML (23.26.2)

Prima esistevano solo per `SELECT … FOR UPDATE` e `LOCK TABLE`; ora valgono anche per `INSERT`, `UPDATE`,
`DELETE` e `MERGE`.

```sql
declare
  e_riga_occupata exception;
  pragma exception_init(e_riga_occupata, -54);
begin
  update hr.employees set salary = salary + 1
  where  employee_id = 100
  wait 3;
exception
  when e_riga_occupata then
    dbms_output.put_line('Riga occupata da un''altra sessione');
end;
/
```

Verificato con la riga 100 bloccata da un'altra sessione: `nowait` dà ORA-00054 subito, `wait 3` dopo 3 secondi; sulle
righe libere l'aggiornamento procede normalmente. Script: `verifiche/plsql/dml_nowait/`.

Esempio completo con nuovi tentativi in un ciclo: `esempi/02_wait_*.sql`. Sulla 23.26.4 il primo tentativo sul
reparto 100, con il dipendente 110 bloccato, dà ORA-00054 dopo 3,01 secondi e l'istruzione viene annullata per intero;
il secondo aggiorna le 6 righe dopo 1,98 secondi, appena l'altra sessione fa rollback.

## Dalla 23ai, ancora poco conosciute

Tutte verificate su 23.26.3 (`verifiche/plsql/01_case_ifexists_boolean.sql` e `02_transpiler_json_vector.sql`).

### Funzioni BOOLEAN usabili in SQL

```sql
create or replace function guadagna_molto(p_sal number) return boolean is
begin
  return p_sal > 15000;
end;
/
select last_name, salary, guadagna_molto(salary) molto
from   hr.employees
where  guadagna_molto(salary);
```

Restituisce King, Garcia e Yang con `MOLTO = TRUE`: la funzione si usa direttamente come condizione.

### CASE con liste di valori e confronti parziali

```sql
case n
  when < 0 then dbms_output.put_line('negativo');
  when 0 then dbms_output.put_line('zero');
  when 1, 3, 5, 7, 9 then dbms_output.put_line('dispari sotto 10');
  when between 10 and 99 then dbms_output.put_line('due cifre');
  when is null then dbms_output.put_line('null');
  else dbms_output.put_line('altro');
end case;
```

Funziona anche nelle espressioni: `case i when 1, 2 then 'basso' when > 3 then 'alto' else 'medio' end`.

Solo in PL/SQL: in una query la stessa CASE dà ORA-00936 (`when < 0`) o ORA-02000 (`when 1, 3, 5`), verificato su
23.26.4. Una funzione PL/SQL che la usa si chiama invece da SQL senza problemi. Esempio completo: `esempi/07_case.sql`.

### `IF [NOT] EXISTS` anche per procedure e package

- `create procedure if not exists p_demo …` non sovrascrive una procedura che esiste già: l'istruzione riesce ma il
  sorgente resta quello di prima.
- `drop procedure if exists p_demo` non dà errore se la procedura non c'è.
- `create or replace procedure if not exists …` dà ORA-11541: le due clausole non si combinano.
- Il secondo `create … if not exists` risponde comunque «Procedure created.» o «Table created.»: una tabella ricreata
  con una colonna in più resta com'era. Esempio completo: `esempi/08_if_not_exists.sql`.

### JSON e record PL/SQL

```sql
declare
  r hr.employees%rowtype;
  j json;
  s varchar2(4000);
begin
  select * into r from hr.employees where employee_id = 100;
  j := json(r);
  select json_serialize(j) into s;
  dbms_output.put_line(s);
end;
/
```

Produce il JSON della riga, con le chiavi non necessariamente nell'ordine delle colonne
(`{"PHONE_NUMBER":"1.515.555.0100","JOB_ID":"AD_PRES","SALARY":24000,…}`). Nel verso opposto
`json_value(doc, '$' returning t_emp)` riempie un record PL/SQL. Sulla 23.26.4 funziona anche
`returning hr.regions%rowtype`, ma solo come espressione PL/SQL, in un'assegnazione: dentro una `select … into` dà
ORA-00911. Esempio completo: `esempi/09_json_record.sql`.

### Conversione automatica da PL/SQL a SQL

```sql
alter session set sql_transpiler = 'ON';
```

Con il parametro attivo (su 23.26.3 è `OFF` di default) Oracle sostituisce una funzione PL/SQL semplice con la sua
espressione. Nel piano `annuale(salary, commission_pct) > 200000` diventa
`"SALARY"*12*(1+NVL("COMMISSION_PCT",0))>200000`: niente passaggio da SQL a PL/SQL a ogni riga.

### `RETURNING OLD` e `NEW`

```sql
update hr.employees set salary = salary * 1.1
where  employee_id = 100
returning old salary, new salary into l_old, l_new;
```

Restituisce 24000 e 26400.

### Tipo `VECTOR` in PL/SQL

```sql
declare
  v1 vector := to_vector('[1, 2, 3]');
  v2 vector := to_vector('[2, 2, 3]');
begin
  dbms_output.put_line(vector_distance(v1, v2, euclidean));
end;
/
```

### `DBMS_DEVELOPER.GET_METADATA`

```sql
select json_serialize(dbms_developer.get_metadata(name => 'REGIONS', schema => 'HR', level => 'BASIC') pretty);
```

Restituisce la struttura della tabella come JSON (colonne, tipi, obbligatorietà).

## Package nuovi o aggiornati

Dalla documentazione, non eseguiti: `DBMS_VECTOR`, `DBMS_VECTOR_CHAIN`, `DBMS_HYBRID_VECTOR`, `DBMS_DICTIONARY_CHECK`;
`DBMS_CRYPTO` con SHA-3, SM2, SM3, SM4 ed ECDH; `DBMS_SQL_FIREWALL.APPEND_ALLOW_LIST_SINGLE_SQL`; digest SHA-256 in
`UTL_HTTP`.

Nel dizionario della Free 23.26.4 (immagine slim) ci sono `DBMS_DICTIONARY_CHECK` (75 sottoprogrammi),
`DBMS_SQL_FIREWALL.APPEND_ALLOW_LIST_SINGLE_SQL` e la specifica di `DBMS_CRYPTO` cita gli algoritmi nuovi;
`DBMS_VECTOR_CHAIN` e `DBMS_HYBRID_VECTOR` invece mancano: l'immagine slim omette alcuni componenti del database.

## Fonti

- [PL/SQL Language Reference 26 – Changes in This Release](https://docs.oracle.com/en/database/oracle/oracle-database/26/lnpls/release-changes.html)
- [RESETTABLE Clause](https://docs.oracle.com/en/database/oracle/oracle-database/26/lnpls/RESETTABLE-clause.html)
- [ORACLE-BASE – RESETTABLE Clause in Oracle AI Database 26ai](https://oracle-base.com/articles/26/resettable-clause-26)
- [Database Reference 26 – Changes in This Release](https://docs.oracle.com/en/database/oracle/oracle-database/26/refrn/changes-this-release-oracle-database-reference.html)
- [All Things SQL – How to stop updates from hanging forever with [no]wait](https://blogs.oracle.com/sql/how-to-stop-updates-from-hanging-forever-with-nowait-in-oracle-ai-database)
- [PL/SQL Packages and Types Reference 26 – Changes in This Release](https://docs.oracle.com/en/database/oracle/oracle-database/26/arpls/release-changes.html)
- [Security Guide 26 – Changes in This Release](https://docs.oracle.com/en/database/oracle/oracle-database/26/dbseg/release-changes.html)
- [ORACLE-BASE – SQL and PL/SQL Enhancements in 23ai/26ai](https://oracle-base.com/articles/23/sql-and-plsql-enhancements-23)
