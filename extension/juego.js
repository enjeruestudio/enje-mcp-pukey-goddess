// Abrir y cerrar el juego con Steam, solo en Windows.
'use strict';
const { execFile } = require('node:child_process');
const EXE = 'PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping.exe', APP = '4150720';
const corre = (que, con) => new Promise((listo) => execFile(que, con, { windowsHide: true }, (fallo, sale) => listo(fallo ? null : String(sale))));

async function abierto() { return (await corre('tasklist.exe', ['/FI', `IMAGENAME eq ${EXE}`, '/NH', '/FO', 'CSV']) ?? '').toLowerCase().includes('.exe'); }
async function abrir() { await corre('explorer.exe', [`steam://rungameid/${APP}`]); }
async function cerrar() {
  await corre('taskkill.exe', ['/IM', EXE, '/F']);
  for (let i = 0; i < 40 && await abierto(); i++) await new Promise((l) => setTimeout(l, 250));
  return !await abierto();
}
module.exports = { abierto, abrir, cerrar };
