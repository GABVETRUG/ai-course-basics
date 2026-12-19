# Verifiche

Gli script usati per verificare il materiale di questa cartella, con lo schema HR ufficiale. Quelli nella cartella
principale e nelle sottocartelle tematiche girano su Oracle AI Database 26ai Free **23.26.3**, la release precedente
alla 23.26.4; quelli di `sulla_23_26_4/` girano su Free **23.26.4** e chiudono i punti aperti del README principale.

## Preparare il database

1. Avvia Oracle Database Free in un container:

   ```bash
   docker run -d --name ora -p 1521:1521 \
     -e ORACLE_PASSWORD=<password_sys> \
     -e APP_USER=hr -e APP_USER_PASSWORD=<password_hr> \
     gvenzl/oracle-free:23.26.3-slim-faststart
   ```

   - Se Docker Hub risponde 429 (troppe richieste), la stessa immagine è su `mirror.gcr.io/gvenzl/oracle-free`.
   - Se all'avvio il log mostra `ORA-00600 [ksipc: no private ips avail for use]`, il container non ha una rete
     utilizzabile: usa `--network host` al posto di `-p 1521:1521`.
   - Per la 23.26.4 usa il tag `23.26.4-slim-faststart`. Con `--network host` due container Oracle Free non partono
     insieme, perché il listener usa la stessa porta: avviane uno alla volta.

2. Installa lo schema HR con gli script ufficiali di
   [oracle-samples/db-sample-schemas](https://github.com/oracle-samples/db-sample-schemas), cartella
   `human_resources`, eseguiti come utente HR:

   ```bash
   for f in hr_create.sql hr_populate.sql hr_code.sql; do
     curl -sSLO "https://raw.githubusercontent.com/oracle-samples/db-sample-schemas/main/human_resources/$f"
     docker cp "$f" "ora:/tmp/$f"
   done
   docker exec -i ora bash -c 'cd /tmp && sqlplus -s hr/<password_hr>@localhost/FREEPDB1' <<'EOF'
   @hr_create.sql
   @hr_populate.sql
   @hr_code.sql
   EOF
   ```

3. Solo per le misure sugli indici (`uuid_indice/`), come SYSDBA:

   ```sql
   alter session set container = FREEPDB1;
   grant select on v_$mystat to hr;
   grant select on v_$statname to hr;
   grant create table to hr;
   ```

## Eseguire gli script

```bash
export CONN=hr/<password_hr>@localhost/FREEPDB1
./esegui.sh plsql/01_case_ifexists_boolean.sql
./esegui_due_sessioni.sh plsql/dml_nowait/sessione1_blocca_100.sql plsql/dml_nowait/sessione2_nowait_wait.sql
```

`esegui_due_sessioni.sh` avvia il primo script subito e il secondo dopo 3 secondi (terzo parametro facoltativo),
poi stampa l'output di entrambi. Serve per i test con i lock e con la ricompilazione dei package. Il nome del
container si cambia con `CONTAINER` (predefinito `ora`).

## Cosa verifica ogni script

| Script | Come si lancia | Risultato su 23.26.3 |
| --- | --- | --- |
| `01_prima_della_23_26_4.sql` | `esegui.sh` | Le nuove sintassi falliscono: ORA-00936 e ORA-00923 (`SELECT *, espr`), ORA-02014 (`FETCH FIRST … FOR UPDATE`), ORA-62433 e ORA-00939 (`UUID(7)`, `UUID(5, …)`), ORA-00904 (`BAR_CHART`, `TUMBLE`), ORA-00922 (`CREATE MACRO`). `GROUP BY ALL`, `TIME_BUCKET` e `SELECT` senza `FROM` funzionano già. |
| `for_update/` | `esegui_due_sessioni.sh for_update/sessione1_blocca_100.sql for_update/sessione2_workaround.sql` | Con il dipendente 100 bloccato, `ROWNUM` e la subquery restituiscono 2 righe su 3; il cursore con `BULK COLLECT … LIMIT 3` restituisce 101, 102, 103 e blocca solo quelle; senza `SKIP LOCKED` il cursore blocca tutte le righe già all'`OPEN`. La sessione 1 tiene il lock per 40 secondi. |
| `uuid_indice/01_tempo_reale.sql` | `esegui.sh` | 200.000 inserimenti riga per riga: foglie e riempimento dell'indice con UUID v4, v7 emulato e `IDENTITY` (nelle prove: 985 e 69%, 1270 e 54%, 374 e 100%; i valori variano con la velocità della macchina). |
| `uuid_indice/02_righe_per_ms.sql` | `esegui.sh` | v7 emulato a 1, 2, 5, 25 e 100 righe per millisecondo: riempimento 100%, 100%, 59%, 51%, 51%. |
| `uuid_indice/03_direct_path.sql` | `esegui.sh`, dopo `02` | Stesso carico a 100 righe/ms: 51% con `INSERT` convenzionale, 100% con `INSERT /*+ APPEND */`. |
| `macro_with/01_dove_si_puo_chiamare.sql` | `esegui.sh` | Macro di tabella e scalare dentro una CTE: ORA-64630. Macro nella query principale di una `WITH`, CTE passata a una macro polimorfica, macro in una inline view: funzionano. |
| `macro_with/02_with_nel_corpo_e_with_function.sql` | `esegui.sh`, dopo `01` | `WITH` nel corpo della macro: funziona se il parametro è fuori dalla `WITH`, ORA-00904 se è dentro. `WITH FUNCTION … SQL_MACRO`: funziona nella query principale, ORA-64630 dentro una CTE. `WITH` annidate: funzionano. |
| `macro_with/03_workaround_e_risultati.sql` | `esegui.sh`, dopo `01` | Soluzione con inline view (reparto 50: 45, reparto 60: 5) e i risultati usati nelle slide. |
| `plsql/01_case_ifexists_boolean.sql` | `esegui.sh` | CASE con liste e confronti parziali; `IF [NOT] EXISTS` (ORA-11541 con `OR REPLACE`); funzione BOOLEAN usata in SQL; sintassi `WAIT`/`NOWAIT` nelle DML; `USER_MACRO_PARAMETERS` non esiste ancora. |
| `plsql/02_transpiler_json_vector.sql` | `esegui.sh` | Transpiler (predicato riscritto nel piano), JSON da un record, `JSON_VALUE` in un record, `VECTOR`, `RETURNING OLD/NEW`, `DBMS_DEVELOPER.GET_METADATA`. |
| `plsql/resettable/01_*` | `esegui.sh plsql/resettable/01_setup_spec_state.sql`, poi `esegui_due_sessioni.sh plsql/resettable/01_sessione_b_usa.sql plsql/resettable/01_sessione_a_ricompila.sql` | Package normale: ORA-04068. Package `RESETTABLE`: nessun errore, il contatore continua (3, 4). |
| `plsql/resettable/02_*` | `esegui.sh plsql/resettable/02_setup_body_e_spec.sql`, poi `esegui_due_sessioni.sh plsql/resettable/02_sessione_b_usa.sql plsql/resettable/02_sessione_a_ricompila.sql` | `RESETTABLE` con le variabili nel body o nella specifica ricompilati: nessun errore, il contatore riparte da 1. |
| `plsql/dml_nowait/` | `esegui_due_sessioni.sh plsql/dml_nowait/sessione1_blocca_100.sql plsql/dml_nowait/sessione2_nowait_wait.sql` | `NOWAIT`: ORA-00054 subito. `WAIT 3`: ORA-00054 dopo 3 secondi. In PL/SQL l'errore arriva come `SQLCODE` -54. |

Alla prima esecuzione alcuni script segnalano ORA-00942 sui `DROP` iniziali: è normale, gli oggetti non esistono
ancora.

## Sulla 23.26.4

Script eseguiti a dicembre 2026 su Free 23.26.4.0.0. Gli errori ORA- e PLS- citati nella colonna dei risultati
sono voluti: gli script li provocano per mostrare cosa non è ancora ammesso. Ogni script toglie gli oggetti che crea.

| Script | Come si lancia | Risultato su 23.26.4 |
| --- | --- | --- |
| `sulla_23_26_4/01_uuid.sql` | `esegui.sh` | `UUID` e `RAW_TO_UUID` chiamati da PL/SQL: ancora PLS-00201; dentro una `SELECT … INTO` funzionano. `IS_UUID`, `RAW_TO_UUID` e `UUID_TO_RAW` accettano v5 e v7. `DEFAULT uuid()` funziona, `DEFAULT uuid(7)` dà ORA-00907. Nello stesso millisecondo la parte casuale della v7 non cresce. |
| `sulla_23_26_4/02_create_macro.sql` | `esegui.sh` | Le macro delle slide; tipo `UNDEFINED` in `USER_OBJECTS`, corpo in `USER_MACROS`, parametri in `USER_MACRO_PARAMETERS`; macro nella `WITH`; errori nel corpo già al `CREATE` (ORA-00936, ORA-00904). Parametro usato dentro una `WITH` del corpo: 45 con `CREATE MACRO`, ORA-00904 con `SQL_MACRO`. Parametro con il nome di una colonna: 107 righe con `CREATE MACRO`, 106 con `SQL_MACRO`, 45 con i nomi qualificati. `DROP MACRO [IF EXISTS]`; PLS-00905 assegnando una macro scalare in PL/SQL. |
| `sulla_23_26_4/03_for_update_*` | `esegui_due_sessioni.sh sulla_23_26_4/03_for_update_sessione1.sql sulla_23_26_4/03_for_update_sessione2.sql` | Con 100 e 101 bloccati dalla sessione 1, `FETCH FIRST 3 … SKIP LOCKED` restituisce 102, 103 e 104 e blocca solo quelle; `NOWAIT` e `WAIT 2` danno ORA-00054; `PARTITION BY` funziona con `FOR UPDATE` e dà ORA-01786 con `SKIP LOCKED`; `OFFSET`, `PERCENT` e `WITH TIES` danno ORA-01786; `WHERE CURRENT OF` funziona. |
| `sulla_23_26_4/04_*` | `esegui.sh sulla_23_26_4/04_coda_prepara.sql`, poi `esegui_due_sessioni.sh sulla_23_26_4/04_worker_a.sql sulla_23_26_4/04_worker_b.sql 1`, poi `esegui.sh sulla_23_26_4/04_coda_risultato.sql` | Due worker sulla stessa coda di 20 lavori: A prende i lavori 1–5, B i lavori 6–10. |
| `sulla_23_26_4/05_bar_chart_e_sessions.sql` | `esegui.sh` | `BAR_CHART`: l'esempio della slide è identico; la barra è completata da spazi fino alla larghezza; il primo ottavo compare a 0,95 ottavi, i successivi a k − 0,5; l'emulazione con `RPAD` e `UNISTR` dà le stesse stringhe in 430.440 combinazioni; un simbolo di due caratteri dà ORA-60708; gli esempi della pagina. `SESSIONS` con `PARTITION BY`: due sessioni per ciascun negozio. |
| `sulla_23_26_4/06_annotazioni_e_agenti.sql` | `esegui.sh` | `UTL_TO_ANNOTATE_DATA` su una tabella e su una procedura; `ALTER PROCEDURE … ANNOTATIONS` dà ORA-00922; `REPLACE` e `REMOVE`, poi ORA-20001 leggendo l'annotazione tolta; annotazioni visibili in `USER_ANNOTATIONS_USAGE`. `DBMS_AI_AGENT.CREATE_AGENT` con `'{}'`: ORA-50700. I sottoprogrammi dei package nuovi. |
| `sulla_23_26_4/08_esempi_della_pagina.sql` | `esegui.sh` | Gli esempi della pagina con la sintassi nuova: `SELECT *, espr` (asterisco in mezzo e ripetuto, colonne invisibili, join, ORA-00918 e ORA-00957 con i nomi duplicati), le macro scritte con `CREATE MACRO` (stessi risultati della slide e della forma PL/SQL, stesso piano), le finestre delle slide e delle vendite, `SESSIONS` con `PARTITION BY`. Tutti gli output coincidono con quelli della pagina. |
| `sulla_23_26_4/09_slide_for_update_sessione2.sql` | `esegui_due_sessioni.sh for_update/sessione1_blocca_100.sql sulla_23_26_4/09_slide_for_update_sessione2.sql` | La query della slide con il dipendente 100 bloccato: 101, 102 e 103, come nella slide. La sessione 1 tiene il lock per 40 secondi. |

Il confronto dei dizionari usa `sulla_23_26_4/confronta_dizionari.sh` e `07_dizionario_estrai.sql`, eseguito come
SYSDBA dentro il container, senza password. Si estraggono gli elenchi da un container alla volta, poi si confrontano:

```bash
sulla_23_26_4/confronta_dizionari.sh estrai <container_23_26_3> dizionari/23.26.3
sulla_23_26_4/confronta_dizionari.sh estrai <container_23_26_4> dizionari/23.26.4
sulla_23_26_4/confronta_dizionari.sh confronta dizionari/23.26.3 dizionari/23.26.4
```

Tra le due immagini slim risultano 4 package nuovi (`DBMS_ADDM_UTIL`, `DBMS_AI_AGENT`, `DBMS_AI_GRAPHRAG`,
`UTL_TO_ANNOTATE_DATA`) e uno tolto (`DBMS_TG_DBG`), 157 sottoprogrammi nuovi, 47 viste nuove, 19 parole chiave nuove e
nessun parametro di inizializzazione nuovo. Le funzioni interne `OPTBARCHART` e `OPTPTFTUMBLE`, `OPTPTFHOP`,
`OPTPTFCUMULATE` e `OPTPTFSESSIONS` della 23.26.3 spariscono, sostituite da `BAR_CHART`, `TUMBLE`, `HOP`, `CUMULATE` e
`SESSIONS`.
