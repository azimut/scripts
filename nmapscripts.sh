#!/bin/bash
set -eu

NMAP="${NMAP:-/usr/bin/nmap}"

while true; do
    filters=(
        $(paste <(ls -1 --color=none /usr/share/nmap/scripts/*.nse |
                      awk -F / '{ print substr($NF, 1, length($NF)-4); }') \
                <(sed -n '/^description = "/s/description = "\(.*\)/\1/p;
                          /^description[ ]*=[ ]*\[\[[[:alpha:]]/s/description = \[\[\(.*\)/\1/p;
                          /^description[ ]*=[ ]*\[\[$/{z;n;p}' \
                      /usr/share/nmap/scripts/*) |
            column -t -l 2                       |
            fzf --tiebreak=begin --print-query   |
            cut -f1 -d ' '
        )
    )
    nsescript="default"
    case "${#filters[@]}" in
        0) break ;;
        1) nsescript="${filters[0]}" ;;
        2) case "${filters[0]}" in
               default|safe|discovery|version)
                   nsescript="${filters[0]}" ;;
               *)  nsescript="${filters[1]}" ;;
           esac
           ;;
    esac
    "${NMAP}" --script-help="${nsescript}" 2>/dev/null |
        sed $'1d; /^http/n; /^[a-z]/s/.*/\e[1m\e[7m&\e[0m/' | less
done
