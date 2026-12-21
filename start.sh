#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
OUTPUT_DIR=""

if [[ -f package.json ]]; then
  if [[ -f package-lock.json ]]; then
    /usr/bin/time -p npm ci --no-audit --no-fund
  else
    /usr/bin/time -p npm install --no-audit --no-fund
  fi
  /usr/bin/time -p npm run build
  if [[ -f dist/index.html ]]; then
    OUTPUT_DIR="$PROJECT_DIR/dist"
  elif [[ -f build/index.html ]]; then
    OUTPUT_DIR="$PROJECT_DIR/build"
  else
    echo 'Build completed, but neither dist/index.html nor build/index.html exists.' >&2
    exit 1
  fi
elif [[ -f index.html ]]; then
  OUTPUT_DIR="$PROJECT_DIR"
elif [[ -f dist/index.html ]]; then
  OUTPUT_DIR="$PROJECT_DIR/dist"
else
  # Keep a browsable, non-empty static output when a repository has no app yet.
  /usr/bin/time -p mkdir -p "$PROJECT_DIR/dist"
  /usr/bin/time -p node --input-type=module - "$PROJECT_DIR/dist/index.html" <<'NODE'
import { writeFileSync } from 'node:fs'
const destination = process.argv[2]
const html = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="theme-color" content="#101513"><title>TACTICAL // Preview Ready</title>
<style>
:root{color-scheme:dark;font-family:Inter,ui-sans-serif,system-ui,sans-serif;background:#101513;color:#e6eadf}*{box-sizing:border-box}body{margin:0;min-height:100vh;background:radial-gradient(ellipse at 50% 30%,#27342c 0,#151b17 48%,#0d100e 100%);display:grid;place-items:center;padding:24px}.panel{width:min(920px,100%);border:1px solid #53634e;background:#111713ed;box-shadow:0 24px 80px #0009;padding:clamp(24px,6vw,64px);position:relative}.panel:before{content:"";position:absolute;inset:8px;border:1px solid #ffffff0c;pointer-events:none}.tag{color:#a7c278;letter-spacing:.22em;font:700 11px/1.5 ui-monospace,monospace}.mark{font-size:clamp(42px,8vw,82px);line-height:.95;letter-spacing:-.07em;font-weight:850;margin:30px 0 18px}.mark span{color:#a7c278}.copy{max-width:560px;color:#aab2a7;line-height:1.75}.status{margin-top:42px;border-top:1px solid #343d34;padding-top:20px;display:flex;align-items:center;gap:12px;color:#c5cfbb;font:600 11px ui-monospace,monospace;letter-spacing:.12em}.dot{width:8px;height:8px;border-radius:50%;background:#a7c278;box-shadow:0 0 14px #a7c278}.coords{position:absolute;right:28px;top:28px;color:#747f70;font:10px ui-monospace,monospace;letter-spacing:.1em}@media(max-width:520px){body{padding:14px}.panel{padding:34px 24px}.coords{position:static;margin-top:24px}}
</style></head><body><main class="panel"><div class="tag">FIELD SYSTEMS / PREVIEW ENVIRONMENT</div><div class="coords">SYS 00.3000 // BUILD ONLINE</div><h1 class="mark">TACTICAL<span><br>OPERATIONS</span></h1><p class="copy">The static preview server is running. This repository does not currently contain an application entry point; add a root <code>index.html</code> or a package build that produces <code>dist/index.html</code> to publish the game.</p><div class="status"><i class="dot"></i> DEPLOYMENT READY · PORT 3000</div></main></body></html>`
writeFileSync(destination, html)
NODE
  OUTPUT_DIR="$PROJECT_DIR/dist"
fi

OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"
export PROJECT_DIR OUTPUT_DIR
if [[ -n "${OPENCODE_WEB_DIR:-}" ]]; then
  /usr/bin/time -p mkdir -p "$OPENCODE_WEB_DIR"
  /usr/bin/time -p node --input-type=module - "$OPENCODE_WEB_DIR/deployment-output.json" <<'NODE'
import { writeFileSync } from 'node:fs'
writeFileSync(process.argv[2], JSON.stringify({ project: process.env.PROJECT_DIR, directory: process.env.OUTPUT_DIR }))
NODE
fi

printf 'Serving %s on 0.0.0.0:%s\n' "$OUTPUT_DIR" "$PORT"
exec /usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$OUTPUT_DIR"
