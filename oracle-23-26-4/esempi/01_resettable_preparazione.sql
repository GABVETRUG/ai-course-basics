-- Esempio 1 · RESETTABLE (23.26.0) · preparazione
-- Due package uguali, con un contatore nella specifica:
-- il secondo è dichiarato RESETTABLE.
create or replace package pkg_normale is
  contatore number := 0;
  procedure incrementa;
end;
/
create or replace package body pkg_normale is
  procedure incrementa is
  begin
    contatore := contatore + 1;
    dbms_output.put_line('normale: ' || contatore);
  end;
end;
/
create or replace package pkg_reset resettable is
  contatore number := 0;
  procedure incrementa;
end;
/
create or replace package body pkg_reset resettable is
  procedure incrementa is
  begin
    contatore := contatore + 1;
    dbms_output.put_line('reset: ' || contatore);
  end;
end;
/
