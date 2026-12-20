-- Esempio 1 · sessione B: usa i due package.
-- Lanciala per prima: durante la pausa la sessione A ricompila i body.
set serveroutput on feedback off
exec pkg_normale.incrementa
exec pkg_normale.incrementa
exec pkg_reset.incrementa
exec pkg_reset.incrementa
-- 8 secondi: intanto la sessione A ricompila
exec dbms_session.sleep(8)
exec pkg_reset.incrementa
exec pkg_normale.incrementa
-- ORA-04068 azzera anche DBMS_OUTPUT
set serveroutput on
exec pkg_normale.incrementa
