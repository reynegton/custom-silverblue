#!/bin/bash
set -euo pipefail

# ==============================================================================
# Script: chrome-pwa-wmclass-fix.sh
# Descrição: Corrige StartupWMClass legado (crx_*) em WebApps/PWAs do Google
#            Chrome (Flatpak/flextop ou nativo) para o padrão Wayland
#            (chrome-<app_id>-<perfil>), evitando agrupamento sob o ícone do
#            Chrome no GNOME Shell.
# ==============================================================================

APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
[ -d "$APPS_DIR" ] || exit 0

shopt -s nullglob
changed=0

for desktop_file in \
    "$APPS_DIR"/com.google.Chrome.flextop.chrome-*.desktop \
    "$APPS_DIR"/chrome-*.desktop; do
    [ -f "$desktop_file" ] || continue

    # Só atua se o arquivo ainda estiver com StartupWMClass legado (crx_*)
    if ! grep -Eq '^StartupWMClass=crx_[A-Za-z0-9_-]+[[:space:]]*$' "$desktop_file"; then
        continue
    fi

    base="$(basename "$desktop_file" .desktop)"
    target_wmclass="${base#com.google.Chrome.flextop.}"

    # Validação defensiva: espera chrome-<id>-<perfil>
    if [[ ! "$target_wmclass" =~ ^chrome-[A-Za-z0-9]+-.+$ ]]; then
        continue
    fi

    tmp_file="$(mktemp)"
    while IFS= read -r line || [ -n "$line" ]; do
        if [[ "$line" =~ ^StartupWMClass=crx_[A-Za-z0-9_-]+[[:space:]]*$ ]]; then
            printf 'StartupWMClass=%s\n' "$target_wmclass"
        else
            printf '%s\n' "$line"
        fi
    done < "$desktop_file" > "$tmp_file"

    if ! cmp -s "$desktop_file" "$tmp_file"; then
        cat "$tmp_file" > "$desktop_file"
        changed=1
    fi
    rm -f "$tmp_file"
done

if [ "$changed" -eq 1 ] && command -v update-desktop-database &>/dev/null; then
    update-desktop-database "$APPS_DIR" 2>/dev/null || true
fi
