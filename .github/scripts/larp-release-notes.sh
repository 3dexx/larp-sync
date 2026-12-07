#!/usr/bin/env bash
set -euo pipefail

commit=$1
base=$2
larp=$3
amd=$4
repository=$5

cat <<'NOTES'
Baixe **larp-windows-amd-UPDATE.zip** e extraia sobre a pasta existente do **Larp** que contém a subpasta `bin`. Aceite substituir os arquivos e inicie como de costume.

O ZIP contém o executável e os shaders. Use uma instalação do Larp já configurada, com seus arquivos de execução e a pasta do jogo apontada no launcher.

- **ZIP UPDATE** — recomendado para atualizar uma instalação AMD existente com o executável e os shaders desta versão.
- **larp.exe** — substitua `Larp/bin/larp.exe` apenas se os shaders e as dependências dessa mesma versão já estiverem instalados.
- **Instalação completa** — use o ZIP base do [fork AMD](https://github.com/iceboerg00/larp-amd/releases) para uma primeira instalação, depois aplique o UPDATE.

## O que entrou nesta mesclagem
NOTES

printf '\nVersão integrada para Windows AMD: [`%s`](https://github.com/%s/commit/%s).\n' "${commit:0:12}" "$repository" "$commit"

tag_de_referencia() {
  local projeto=$1 revisao=$2 padrao=$3
  local tags sha ref tag
  tags=$(git ls-remote --tags "https://github.com/$projeto.git") || return 1

  while read -r sha ref; do
    tag=${ref#refs/tags/}
    if [[ "$tag" =~ $padrao ]] && git merge-base --is-ancestor "$sha" "$revisao" 2>/dev/null; then
      printf '%s\n' "$tag"
      return
    fi
  done < <(printf '%s\n' "$tags" | sed 's/\^{}$//' | LC_ALL=C sort -k2,2Vr)

  return 1
}

origem() {
  local nome=$1 projeto=$2 revisao=$3 padrao=$4
  shift 4
  printf '\n### %s\n\n' "$nome"
  local tag
  if tag=$(tag_de_referencia "$projeto" "$revisao" "$padrao"); then
    printf 'Tag de referência: [`%s`](https://github.com/%s/tree/%s).\n\n' "$tag" "$projeto" "$tag"
  fi
  printf 'Commit da branch `main` incluído: [`%s`](https://github.com/%s/commit/%s).\n\n' "${revisao:0:12}" "$projeto" "$revisao"

  if [[ -z "$base" ]]; then
    return
  fi

  local total
  total=$(git rev-list --count --no-merges "$revisao" "^$base" "$@")
  if [[ "$total" == 0 ]]; then
    echo 'Nenhum commit novo desta origem nesta atualização.'
    return
  fi

  local sha assunto
  while IFS=$'\t' read -r sha assunto; do
    assunto=${assunto//&/\&amp;}
    assunto=${assunto//</\&lt;}
    assunto=${assunto//>/\&gt;}
    printf -- '- [`%s`](https://github.com/%s/commit/%s) <code>%s</code>\n' "${sha:0:8}" "$projeto" "$sha" "$assunto"
  done < <(git log --no-merges -n 12 --format='%H%x09%s' "$revisao" "^$base" "$@")

  if (( total > 12 )); then
    printf '\nMostrando 12 de %s commits.\n' "$total"
  fi
}

origem 'Larp principal' gamingwithhomie/larp "$larp" '^v[0-9]+\.[0-9]+\.[0-9]+$'
origem 'Fork AMD' iceboerg00/larp-amd "$amd" '^v[0-9]{4}\.[0-9]{2}\.[0-9]{2}-amd-[0-9]+(\.[0-9]+)*$' "^$larp"

if [[ -n "$base" ]]; then

  portados=$(git log --first-parent --no-merges --format=%b "$base..$commit" |
    sed -nE 's/^\(cherry picked from commit ([0-9a-f]{40})\)$/\1/p')
  if [[ -n "$portados" ]]; then
    printf '\n### Mudanças do Larp principal incorporadas individualmente\n\n'
    echo 'Esta edição usa o código do fork AMD como base. As mudanças abaixo foram portadas do Larp principal nesta atualização.'
    echo
    while IFS= read -r sha; do
      printf -- '- [`%s`](https://github.com/gamingwithhomie/larp/commit/%s)\n' "${sha:0:8}" "$sha"
    done <<< "$portados"
  fi
  printf '\n[Ver todas as alterações em relação à versão anterior](https://github.com/%s/compare/%s...%s)\n' "$repository" "$base" "$commit"
fi
