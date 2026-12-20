# Esempi completi

Gli script delle dieci slide «Esempio completo» del mazzo «Novità PL/SQL 26ai». Ogni slide mostra lo stesso codice
dello script e l'output ottenuto su Oracle AI Database 26ai Free 23.26.4 con lo schema HR.

| Script | Argomento | Release | Sessioni |
| --- | --- | --- | --- |
| `01_resettable_preparazione.sql`, `01_resettable_sessione_b.sql`, `01_resettable_sessione_a.sql` | `RESETTABLE` contro ORA-04068 | 23.26.0 | 2 |
| `02_wait_sessione_1.sql`, `02_wait_sessione_2.sql` | `WAIT` in una `UPDATE`, con nuovi tentativi | 23.26.2 | 2 |
| `03_worker_preparazione.sql`, `03_worker_sessione_a.sql`, `03_worker_sessione_b.sql` | coda di lavori con `FETCH FIRST … FOR UPDATE SKIP LOCKED` | 23.26.4 | 2 |
| `04_macro_tabella.sql` | `CREATE MACRO` di tabella: vista con parametri e vista polimorfica | 23.26.4 | 1 |
| `05_macro_scalari_with.sql` | macro scalari dentro una `WITH` e in PL/SQL | 23.26.4 | 1 |
| `06_uuid.sql` | `UUID` versione 4 e 7, da SQL e da PL/SQL | 23.26.4 | 1 |
| `07_case.sql` | `CASE` con liste e confronti parziali | 23ai | 1 |
| `08_if_not_exists.sql` | `CREATE … IF NOT EXISTS` non sostituisce ciò che esiste | 23ai | 1 |
| `09_json_record.sql` | da un record PL/SQL al JSON e ritorno | 23ai | 1 |
| `10_dbms_developer.sql` | `DBMS_DEVELOPER.GET_METADATA` letto con `JSON_TABLE`, distanze tra `VECTOR` | 23ai | 1 |
| `99_pulizia.sql` | toglie gli oggetti creati dagli esempi | | 1 |

Gli script usano le tabelle di HR e creano gli oggetti nello schema corrente: vanno eseguiti in uno schema di prova.

## Come eseguirli

Con SQL*Plus o SQLcl gli esempi da 04 a 10 si lanciano con `@04_macro_tabella.sql` e così via.

Gli esempi da 01 a 03 hanno bisogno di due sessioni aperte nello stesso momento:

1. **RESETTABLE**: eseguire `01_resettable_preparazione.sql`, poi lanciare `01_resettable_sessione_b.sql` e, entro
   pochi secondi, mentre la sessione B è in pausa, `01_resettable_sessione_a.sql` nell'altra sessione.
2. **WAIT**: lanciare `02_wait_sessione_1.sql`, che tiene bloccato il dipendente 110 per 6 secondi, e un secondo dopo
   `02_wait_sessione_2.sql`.
3. **Worker**: eseguire `03_worker_preparazione.sql`, poi lanciare `03_worker_sessione_a.sql` e un secondo dopo
   `03_worker_sessione_b.sql`, che alla fine stampa la ripartizione dei lavori.

Con Oracle in un container Docker si possono usare gli script di `../verifiche`, che lanciano la seconda sessione dopo
il ritardo indicato:

```bash
cd ../verifiche
export CONTAINER=<nome del container> CONN=hr/<password>@localhost/FREEPDB1
./esegui.sh ../esempi/01_resettable_preparazione.sql
./esegui_due_sessioni.sh ../esempi/01_resettable_sessione_b.sql ../esempi/01_resettable_sessione_a.sql 3
./esegui_due_sessioni.sh ../esempi/02_wait_sessione_1.sql ../esempi/02_wait_sessione_2.sql 1
./esegui.sh ../esempi/03_worker_preparazione.sql
./esegui_due_sessioni.sh ../esempi/03_worker_sessione_a.sql ../esempi/03_worker_sessione_b.sql 1
./esegui.sh ../esempi/04_macro_tabella.sql
```

## Output su 23.26.4

| Esempio | Risultato |
| --- | --- |
| 01 | Sessione B: `normale: 1`, `normale: 2`, `reset: 1`, `reset: 2`; dopo la ricompilazione `reset: 3`, poi ORA-04068 (con ORA-04061, ORA-04065, ORA-06508, ORA-06512) su `pkg_normale`, che alla chiamata successiva riparte da `normale: 1`. |
| 02 | `tentativo 1: ORA-00054`, `6 righe aggiornate`, `Elapsed: 00:00:04.99`. Con una copia strumentata: primo tentativo 3,01 s, secondo 1,98 s. |
| 03 | Worker A: lavori 1 2 3 4 5; worker B: 6 7 8 9 10; ancora liberi: da 11 a 20. |
| 04 | 10 Administration senza assunti dopo il 2015, 20 Marketing 1, 30 Purchasing 4; in `USER_MACROS` `DEPT_TOTALS` e `GET_3_ROWS` con un parametro ciascuna. |
| 05 | Errazuriz, Alberto · Gietz, William · Martinez, Michael · Ozer, Lisa · Venzl, Timothy · Zlotkey, Eleni; in PL/SQL `King, Steven`. |
| 06 | I v4 sono casuali; i v7 della stessa query condividono le prime 12 cifre, il timestamp in millisecondi. La riga inserita con `uuid(7)` è un v7, quella con `DEFAULT uuid()` un v4. |
| 07 | −5 negativo, 7 dispari, 42 due cifre, null nullo, 8 altro; la stessa `CASE` in una query dà ORA-00936. |
| 08 | «Procedure created.» due volte, ma l'esecuzione stampa `versione 1`; la seconda `DROP … IF EXISTS` non dà errore; `OR REPLACE` con `IF NOT EXISTS` dà ORA-11541; la tabella ricreata con una colonna in più ha ancora la sola colonna `ID`. |
| 09 | `{"REGION_ID":10,"REGION_NAME":"Europe"}` e `99 Antartide`. |
| 10 | Le quattro colonne di `DEPARTMENTS` con tipo e obbligatorietà; distanza euclidea 1.0000, coseno 0.0277. |

## Cosa è emerso

- Basta `alter package … compile body` per provocare ORA-04068 nelle altre sessioni.
- L'ordine delle chiamate conta: se dopo la ricompilazione si chiama per primo il package senza `RESETTABLE`,
  ORA-04068 scarta lo stato di tutti i package della sessione e anche quello `RESETTABLE` riparte da 1.
- Con `WAIT n` l'istruzione intera fallisce dopo n secondi, anche sulle righe libere; un nuovo tentativo procede appena
  il lock viene rilasciato.
- Le forme estese del `CASE` valgono solo in PL/SQL: in SQL `when < 0` dà ORA-00936 e `when 1, 3, 5` dà ORA-02000.
- `json_value(… returning hr.regions%rowtype)` funziona come espressione PL/SQL; dentro una `select … into` dà
  ORA-00911.
- `CREATE … IF NOT EXISTS` risponde «created» anche quando non fa nulla.
