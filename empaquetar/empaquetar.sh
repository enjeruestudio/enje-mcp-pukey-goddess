#!/bin/bash
# Uso: empaquetar.sh carpeta/de/salida /ruta/node.exe /ruta/NODE-LICENSE
set -e
AQUI=$(cd "$(dirname "$0")/.." && pwd); SALIDA=$1; V=$(node -p "require('$AQUI/extension/package.json').version")
T=$(mktemp -d); mkdir -p "$SALIDA" "$T/ext"
cp "$AQUI"/extension/*.js "$AQUI/extension/package.json" "$AQUI/extension/package-lock.json" "$T/ext/"
npm --prefix "$T/ext" ci --omit=dev --no-audit --no-fund --silent
cp "$2" "$T/ext/node.exe"; cp "$3" "$T/ext/NODE-LICENSE"
cat > "$T/ext/manifest.json" <<J
{
  "manifest_version": "0.3",
  "name": "enje-mcp-pukey",
  "display_name": "ENJE MCP para Pukey Goddess",
  "version": "$V",
  "description": "Juega a PUKEY GODDESS SHOT TRICK con tu IA: rondas enteras, cartas, almas y consejos. Necesita UE4SS y el mod ENJE MCP en el juego.",
  "author": { "name": "ENJERUNIEH" },
  "tools_generated": true,
  "compatibility": { "platforms": ["win32"] },
  "server": {
    "type": "binary",
    "entry_point": "node.exe",
    "mcp_config": { "command": "\${__dirname}/node.exe", "args": ["\${__dirname}/principal.js"] }
  }
}
J
rm -f "$SALIDA/enje-mcp-pukey-$V.mcpb"; (cd "$T/ext" && zip -qr "$SALIDA/enje-mcp-pukey-$V.mcpb" .)
# El mod, sin el archivo de pruebas.
mkdir -p "$T/EnjeMCP/Scripts"; cp "$AQUI"/mod/EnjeMCP/Scripts/*.lua "$T/EnjeMCP/Scripts/"; rm -f "$T/EnjeMCP/Scripts/desarrollo.lua"; : > "$T/EnjeMCP/enabled.txt"
[ -f "$AQUI/empaquetar/LEEME.txt" ] && cp "$AQUI/empaquetar/LEEME.txt" "$T/"
rm -f "$SALIDA/enje-mcp-pukey-mod-$V.zip"; (cd "$T" && zip -qr "$SALIDA/enje-mcp-pukey-mod-$V.zip" EnjeMCP $( [ -f LEEME.txt ] && echo LEEME.txt))
rm -rf "$T"; ls -la "$SALIDA"
