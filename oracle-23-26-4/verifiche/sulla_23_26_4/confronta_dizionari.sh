#!/usr/bin/env bash
# Confronta il dizionario di due release di Oracle Free, per esempio 23.26.3 e 23.26.4: package, sottoprogrammi,
# argomenti, viste, parole chiave, funzioni SQL e parametri aggiunti o tolti.
#
# Uso:
#   ./confronta_dizionari.sh estrai <container> <cartella>        estrae gli elenchi da un container avviato
#   ./confronta_dizionari.sh confronta <cartella_vecchia> <cartella_nuova>
#
# L'estrazione si collega come SYSDBA dentro il container, senza password. I container si possono avviare uno alla
# volta: con --network host due container Oracle Free non partono insieme, perché il listener usa la stessa porta.
set -euo pipefail

elenchi="package sottoprogrammi argomenti viste parole_chiave funzioni_sql parametri"
dir="$(cd "$(dirname "$0")" && pwd)"

case "${1:-}" in
  estrai)
    container="$2"
    out="$3"
    mkdir -p "$out"
    docker cp "$dir/07_dizionario_estrai.sql" "$container:/tmp/07_dizionario_estrai.sql"
    docker exec "$container" sqlplus -s / as sysdba @/tmp/07_dizionario_estrai.sql < /dev/null
    for e in $elenchi; do
      docker cp "$container:/tmp/dizionario_$e.txt" "$out/$e.txt"
    done
    echo "Elenchi di $container in $out/"
    ;;
  confronta)
    vecchia="$2"
    nuova="$3"
    for e in $elenchi; do
      nuovi="$(comm -13 <(sort -u "$vecchia/$e.txt") <(sort -u "$nuova/$e.txt"))"
      tolti="$(comm -23 <(sort -u "$vecchia/$e.txt") <(sort -u "$nuova/$e.txt"))"
      echo "=== $e: $(grep -c . <<< "$nuovi" || true) nuovi, $(grep -c . <<< "$tolti" || true) tolti"
      # gli argomenti sono centinaia: per quelli conta solo i totali
      if [ "$e" != argomenti ]; then
        if [ -n "$nuovi" ]; then sed 's/^/+ /' <<< "$nuovi"; fi
        if [ -n "$tolti" ]; then sed 's/^/- /' <<< "$tolti"; fi
      fi
    done
    ;;
  *)
    echo "Uso: $0 estrai <container> <cartella> | confronta <cartella_vecchia> <cartella_nuova>" >&2
    exit 1
    ;;
esac
