#!/bin/bash
set -eu

NMAP="${NMAP:-/usr/bin/nmap}"

highlight() { sed $'/^https:/n; /^[a-z]/s/.*/\e[1m\e[7m&\e[0m/'; }
capitalize() { awk '{ print toupper(substr($0,1,1)) substr($0,2) }'; }

while true; do
    filters=(
        $(paste <(ls -1 --color=none /usr/share/nmap/scripts/*.nse |
                      awk -F / '{ print substr($NF, 1, length($NF)-4); }') \
                <(sed -n '/^description = "/s/description = "\(.*\)/\1/p;
                          /^description[ ]*=[ ]*\[\[[[:alpha:]]/s/description = \[\[\(.*\)/\1/p;
                          /^description[ ]*=[ ]*\[\[$/{z;n;p}' \
                          /usr/share/nmap/scripts/* |
                      capitalize) |
            column --table --table-columns-limit 2     |
            fzf --bind=ctrl-n:down-match,ctrl-p:up-match,alt-n:next-history,alt-p:prev-history,alt-v:half-page-up,ctrl-v:half-page-down \
                --tiebreak=begin --print-query --history=$HOME/.cache/nmapscripts.history.log |
            awk '{ if (NF>1 && match($2,"^[A-Z]")) { print $1 } else { print }  }'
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
        *) nsescript="${filters[@]}";;
    esac
    nsefile="/usr/share/nmap/scripts/${nsescript}.nse"
    if [[ -f ${nsefile} ]]; then
        nsehelp="$(${NMAP} --script-help=${nsescript} | sed 1,3d)"
        bat --pager=builtin --file-name="${nsescript}" --file-name "${nsefile}" --theme 'Catppuccin Frappe' \
            <(echo "${nsehelp}") \
            "${nsefile}"
    else
        "${NMAP}" --script-help="${nsescript}" |
            sed 1d |
            highlight |
            less
    fi
done
