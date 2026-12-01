#!/bin/bash
# ══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
# volta.sh — o COMANDO INICIAL de uma VPS nova da Atle (o «Passo 3» do LEIA-ME desta pasta).
#
# O titular guarda UMA linha (o publicar_volta.sh mostra e grava em /var/lib/atle/foto/volta-link.txt):
#   curl -fsSL https://raw.githubusercontent.com/informaticaatle/atle-volta/<SHA_DO_COMMIT>/volta.sh -o volta.sh && bash volta.sh
# O link é FIXADO NUM COMMIT: o que ele baixa não muda depois de publicado (outro push no repositório não altera
# aquele commit). Este volta.sh vem com o commit do kit e o sha256 de cada arquivo ESCRITOS pelo publicar_volta.sh, e
# baixa o resto do MESMO commit do kit:
#   atle-volta-total        o script que monta a VPS inteira a partir da última foto do Google Drive
#   gdrive-backup.json.gpg  a chave do Google (e os dados internos da volta), CIFRADA com a senha dos backups
#   SHA256SUMS              a conferência dos dois
# Cada arquivo tem de bater com o sha256 escrito aqui E com o SHA256SUMS daquele commit. Não bateu: tenta de novo e,
# se continuar, diz o que fazer (nunca beco sem saída).
#
# Uso: o comando acima; com --teste no fim, VPS de teste (nada sai dos sistemas para a internet). O que vier depois de
# volta.sh vai para o atle-volta-total (--teste, --data AAAAMMDD, --so <sistema>…).
# ══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
set -uo pipefail
umask 077

# escritos pelo publicar_volta.sh (no repositório público estão preenchidos; aqui é o modelo)
KIT_COMMIT="fd7f2a6c7ca6d04f3c091b933f7219585694a0d4"
SHA_ATLE_VOLTA_TOTAL="1b90aa3498050c810bf7a580c592b398508ba50cfd54db9e2710b97ef01caed5"
SHA_GDRIVE="deb5949ae2a9bf04d3468a8fdc29d5a4213f5a7dfcc0277264aaa4cd463e3bad"
SHA_SUMS="15746dcc7318ca429a194cf9f723b82d8b114697a7b7a50a0f9b3603e4ef5780"
ENDERECO_PUBLICO="${ATLE_VOLTA_BASE:-https://raw.githubusercontent.com/informaticaatle/atle-volta}"
[ -n "${ATLE_VOLTA_KIT_COMMIT:-}" ] && KIT_COMMIT=$ATLE_VOLTA_KIT_COMMIT   # (a bateria)

PASTA=${ATLE_VOLTA_PASTA:-/root/volta}
SAIDA="     O que fazer: 1) rode de novo o MESMO comando (a internet pode ter cortado o download);
     2) se continuar, avise quem cuida da TI e use o caminho de reserva: o guia manual LEIA-ME-VOLTA.txt, na raiz
        do Google Drive dos backups (atle-backups), que volta tudo pelos pacotes (atle-volta-total --pacotes)."
parar() { echo "🔴 $*"; echo "$SAIDA"; exit 1; }
[ "$(id -u)" = 0 ] || { echo "🔴 Entre como root: digite  sudo -i  , aperte Enter e cole o comando de novo."; exit 1; }
case "$KIT_COMMIT" in @*|"") parar "este volta.sh é o MODELO (não foi publicado pelo publicar_volta.sh): use a linha guardada pelo titular, com o link fixado num commit." ;; esac
command -v curl >/dev/null || { apt-get update -qq && apt-get install -y -qq curl; }
mkdir -p "$PASTA"; chmod 700 "$PASTA"
confere() { # arquivo sha-esperado → 0 se bate (sem valor escrito: só o SHA256SUMS confere)
  case "$2" in @*|"") return 0 ;; esac
  [ "$(sha256sum < "$1" | cut -d' ' -f1)" = "$2" ]
}
baixar() { # → 0 quando os 3 arquivos chegaram e batem
  local f
  for f in atle-volta-total gdrive-backup.json.gpg SHA256SUMS; do
    curl -fsSL --retry 3 "$ENDERECO_PUBLICO/$KIT_COMMIT/$f" -o "$PASTA/$f.baixando" || { echo "   não baixou $f"; return 1; }
    mv -f "$PASTA/$f.baixando" "$PASTA/$f"
  done
  confere "$PASTA/SHA256SUMS" "$SHA_SUMS" && confere "$PASTA/atle-volta-total" "$SHA_ATLE_VOLTA_TOTAL" && confere "$PASTA/gdrive-backup.json.gpg" "$SHA_GDRIVE" \
    || { echo "   um arquivo não é o que foi publicado (o sha256 escrito neste volta.sh não bate)"; return 1; }
  ( cd "$PASTA" && sha256sum -c --quiet SHA256SUMS ) || { echo "   os arquivos não batem com o SHA256SUMS do commit"; return 1; }
}
echo "▶ Baixando o kit da volta (commit ${KIT_COMMIT:0:12}) de $ENDERECO_PUBLICO"
if ! baixar; then
  echo "   tentando de novo em 10 s…"; sleep 10
  baixar || parar "o kit da volta não chegou inteiro e conferido."
fi
chmod 700 "$PASTA/atle-volta-total"
ln -sf "$PASTA/atle-volta-total" "${ATLE_VOLTA_LINK:-/usr/local/bin/atle-volta-total}"
echo "✅ baixado e conferido (cada arquivo é o do commit publicado). Começando…"
exec bash "$PASTA/atle-volta-total" "$@"
