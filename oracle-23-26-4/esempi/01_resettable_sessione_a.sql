-- Esempio 1 · sessione A: lanciala mentre la sessione B è in pausa.
alter package pkg_normale compile body;
alter package pkg_reset compile body;
