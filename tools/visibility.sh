#!/usr/bin/env bash
# Cambia la visibilidad del repositorio.
set -euo pipefail
REPO="VANGUARDMONITOR/vgm-login-banner"
case "${1:-}" in
  public) gh repo edit "$REPO" --visibility public --accept-visibility-change-consequences ;;
  private) gh repo edit "$REPO" --visibility private --accept-visibility-change-consequences ;;
  *) echo "Uso: $0 public|private"; exit 2 ;;
esac
gh repo view "$REPO" --json visibility --jq .visibility
