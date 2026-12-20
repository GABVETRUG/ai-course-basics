-- Toglie gli oggetti creati dagli esempi 01-10 nello schema corrente.
drop package if exists pkg_normale;
drop package if exists pkg_reset;
drop procedure if exists lavora;
drop table if exists coda purge;
drop macro if exists dept_totals;
drop macro if exists get_3_rows;
drop macro if exists formatted_name;
drop macro if exists contains_z;
drop function if exists classe;
drop procedure if exists saluta;
drop table if exists ordini purge;
drop table if exists clienti purge;
