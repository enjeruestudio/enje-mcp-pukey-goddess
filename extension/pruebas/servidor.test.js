'use strict';
const test = require('node:test'), assert = require('node:assert/strict');
const fs = require('node:fs/promises'), { tmpdir } = require('node:os'), { join } = require('node:path');
const { Client } = require('@modelcontextprotocol/sdk/client/index.js');
const { InMemoryTransport } = require('@modelcontextprotocol/sdk/inMemory.js');
const { Puerta } = require('../puerta.js'), { crearServidor } = require('../servidor.js');

/** Un mod de mentira que contesta en la carpeta como el de verdad. */
async function monta(contesta) {
  const c = await fs.mkdtemp(join(tmpdir(), 'pukey-')); let visto = 0; const pedidas = [];
  const reloj = setInterval(async () => {
    const o = await fs.readFile(join(c, 'orden.json'), 'utf8').then(JSON.parse).catch(() => null);
    if (!o || o.n === visto) return; visto = o.n; pedidas.push(o);
    const dice = (r) => fs.writeFile(join(c, 'r.nueva'), JSON.stringify({ n: o.n, ...r })).then(() => fs.rename(join(c, 'r.nueva'), join(c, 'respuesta.json')));
    contesta(o, dice);
  }, 10);
  const veces = []; const juego = { abierto: async () => false, abrir: async () => veces.push('abrir'), cerrar: async () => true };
  const s = crearServidor(new Puerta(c), juego); const cli = new Client({ name: 'prueba', version: '1' });
  const [a, b] = InMemoryTransport.createLinkedPair(); await Promise.all([s.connect(a), cli.connect(b)]);
  const llama = async (name, args = {}) => { const r = await cli.callTool({ name, arguments: args }); return { mal: r.isError, texto: r.content[0].text, da: r.isError ? null : JSON.parse(r.content[0].text) }; };
  return { llama, cli, pedidas, veces, fin: async () => { clearInterval(reloj); await cli.close(); await fs.rm(c, { recursive: true, force: true }); } };
}

test('ver, negar y buscar en el catálogo', async () => {
  const m = await monta((o, d) => d(o.orden === 'estado' ? { da: { espera: 'bar', monedas: 5 } } : o.orden === 'catalogo' ? { da: { almas: [{ nombre: 'Alma ebria', hace: 'límite' }, { nombre: 'Otra', hace: 'x' }] } } : { no: 'No se puede.' }));
  assert.equal((await m.llama('ver_partida')).da.monedas, 5);
  assert.equal((await m.llama('catalogo', { buscar: 'ebria' })).da.almas.length, 1);
  const no = await m.llama('beber', { vaso: 2 }); assert.ok(no.mal); assert.equal(no.texto, 'No se puede.');
  assert.deepEqual(m.pedidas.at(-1).con, { vaso: 2 });
  await m.fin();
});
test('jugar sola avisa del avance, no mezcla órdenes y acaba', async () => {
  let dice; const m = await monta((o, d) => { if (o.orden === 'partida') { dice = d; d({ sigue: true, da: { dicho: 'Turno 1' } }); } else d({ da: { espera: 'botellas' } }); });
  const uno = await m.llama('jugar_sola', { segundos: 5 }); assert.equal(uno.da.sigue, true); assert.equal(uno.da.dicho, 'Turno 1');
  assert.ok((await m.llama('beber', { vaso: 1 })).mal); assert.equal((await m.llama('ver_partida')).da.espera, 'botellas');
  await dice({ da: { dicho: 'Fin' } });
  const dos = await m.llama('ver_avance', { segundos: 5 }); assert.equal(dos.da.sigue, false); assert.equal(dos.da.dicho, 'Fin');
  assert.ok((await m.llama('ver_avance', { segundos: 5 })).mal);
  await m.fin();
});
test('lo que borra pide confirmación y la guía no está vacía', async () => {
  const m = await monta((o, d) => d({ da: true }));
  assert.ok((await m.cli.callTool({ name: 'partida_nueva', arguments: {} })).isError); assert.equal(m.pedidas.length, 0);
  await m.llama('abrir_juego'); assert.deepEqual(m.veces, ['abrir']);
  for (const tema of require('../guia.js').temas) assert.ok((await m.llama('guia', { tema })).da.texto.length > 100);
  await m.fin();
});

test('si el juego se reinicia a media partida, no se queda esperando para siempre', async () => {
  let jugando = true;
  const m = await monta((o, d) => { if (o.orden === 'partida') { if (!jugando) d({ da: { dicho: 'Otra' } }); } else if (o.orden === 'version') d({ da: { jugando } }); else d({ da: { espera: 'bar' } }); });
  assert.equal((await m.llama('jugar_sola', { segundos: 5 })).da.sigue, true);
  assert.ok((await m.llama('beber', { vaso: 1 })).mal);
  jugando = false;
  const r = await m.llama('ver_avance', { segundos: 5 }); assert.equal(r.da.sigue, false); assert.equal(r.da.estado.espera, 'bar');
  assert.equal((await m.llama('jugar_sola', { segundos: 5 })).da.dicho, 'Otra');
  await m.fin();
});
