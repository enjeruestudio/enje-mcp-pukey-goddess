// ENJE MCP para Pukey Goddess. Autor: ENJERUNIEH.
'use strict';
const { McpServer } = require('@modelcontextprotocol/sdk/server/mcp.js');
const { z } = require('zod');
const { guia, temas } = require('./guia.js');
const { version } = require('./package.json');

const instrucciones = 'Herramientas para jugar a PUKEY GODDESS SHOT TRICK con la partida que el jugador tiene abierta. ' +
  'Lo más rápido es jugar_sola, que lleva rondas enteras y compra en el bar; luego ver_avance hasta que acabe. Para decidir tú cada jugada, ver_partida da la mesa, tu mano y las mejores jugadas. ' +
  'Solo se ve lo que vería el jugador: un vaso tapado sigue tapado. Gana quien no llegue a su límite. ' +
  'No uses Enfriamiento salvo que se busque ese final: baja el límite para siempre. Pregunta al jugador antes de empezar una partida nueva, reiniciar el juego, perder a propósito o elegir una respuesta que lleve a un final. ' +
  'Si una orden no contesta a tiempo, mira ver_partida antes de repetirla.';

function crearServidor(puerta, juego) {
  const s = new McpServer({ name: 'enje-mcp-pukey', title: 'ENJE MCP para Pukey Goddess', version }, { instructions: instrucciones });

  const contar = async (que) => {
    try { return { content: [{ type: 'text', text: JSON.stringify(await que) }] }; }
    catch (motivo) { return { isError: true, content: [{ type: 'text', text: motivo instanceof Error ? motivo.message : String(motivo) }] }; }
  };
  const pone = (nombre, title, description, inputSchema, f, annotations = {}) =>
    s.registerTool(nombre, { title, description, inputSchema, annotations: { openWorldHint: false, destructiveHint: false, ...annotations } }, (con) => contar(f(con)));
  const pide = (orden) => (con) => puerta.pedir(orden, con);
  const espera = z.int().min(5).max(200).default(45).describe('Segundos que se espera antes de contar cómo va');

  pone('ver_partida', 'Ver la partida', 'Qué espera el juego, ebriedad y límite de los dos, monedas, velas, vasos, mano, trucos y objetos del bar, con lo que haría el mod y las mejores jugadas calculadas.', { rebasar: z.int().min(0).max(40).default(0).describe('Aconsejar para pasar el límite de Femme en tantos puntos') }, pide('estado'), { readOnlyHint: true });
  pone('jugar_sola', 'Jugar sola', 'El mod juega rondas enteras: elige botellas, cartas y vasos, compra almas en el bar y empieza la siguiente. Para ante una decisión que no conoce.', {
    rondas: z.int().min(1).max(99).default(1).describe('Cuántas rondas jugar'),
    rebasar: z.int().min(0).max(40).default(0).describe('Pasar el límite de Femme en tantos puntos; con 10 en el nivel 3 se abre su cuarto'),
    beso: z.boolean().default(false).describe('Buscar el Asmoretto y usar el Beso vomitivo en cuanto se pueda: da el Fragmento de la diosa'),
    vaso99: z.boolean().default(false).describe('Buscar un vaso de graduación 99 justa, para su logro. Juega peor mientras lo busca'),
    logros: z.boolean().default(false).describe('Aceptar los trucos de Femme que traen los logros Mala borrachera y Astatequila, si se puede hacer sin perder'),
    limite0: z.boolean().default(false).describe('Usar Enfriamiento hasta quedarse con límite 0, para el final AUTOCONTAMINACIÓN. Acaba con la partida en curso'),
    cero: z.boolean().default(false).describe('Gastar en cambios hasta quedarse en 0 monedas justas, para su logro'),
    perder: z.int().min(0).max(40).default(0).describe('Perder la ronda a propósito pasándose en tantos puntos; gasta una vela. Solo si el jugador lo pide. 0 es jugar a ganar'),
    elige: z.union([z.string(), z.array(z.string())]).optional().describe('Texto exacto de la respuesta (o varias) que se dará si el juego pregunta algo que el mod no decide solo'),
    segundos: espera,
  }, ({ segundos, perder, ...con }) => puerta.jugar('partida', perder ? { ...con, perder } : con, segundos * 1000));
  pone('jugar_turnos', 'Jugar unos turnos', 'El mod juega solo unos turnos de la ronda actual y devuelve el mando.', {
    turnos: z.int().min(1).max(99).default(1), rebasar: z.int().min(0).max(40).default(0), segundos: espera,
  }, ({ segundos, ...con }) => puerta.jugar('jugar', con, segundos * 1000));
  pone('ver_avance', 'Ver cómo va', 'Espera y cuenta cómo va lo que el mod está jugando solo.', { segundos: espera }, ({ segundos }) => puerta.avance(segundos * 1000), { readOnlyHint: true });
  pone('parar', 'Parar', 'Pide al mod que deje de jugar solo al acabar lo que tiene a medias.', {}, async () => {
    const r = await puerta.pedir('parar', {}); return puerta.larga ? puerta.avance(60_000) : r;
  });

  pone('continuar', 'Continuar la partida', 'Desde el logotipo o el título, entra en la partida guardada. En la partida, pasa los diálogos y animaciones hasta la siguiente decisión.', {}, pide('continuar'));
  pone('botellas', 'Botellas del turno', 'Acepta las tres botellas o las cambia por otras. El primer cambio del turno es gratis; los demás cuestan monedas.', { cambiar: z.boolean().default(false) }, pide('botellas'));
  pone('truco', 'Truco de Femme', 'Acepta la regla que propone Femme o la cambia pagando.', { cambiar: z.boolean().default(false) }, pide('truco'));
  pone('usar_carta', 'Usar una carta', 'Usa una carta de la mano. Algunas necesitan un vaso.', { nombre: z.string(), vaso: z.int().min(1).max(3).optional() }, pide('carta'));
  pone('descartar', 'Descartar cartas', 'Descarta cartas cuando no caben en la mano.', { nombres: z.array(z.string()).min(1) }, pide('descartar'));
  pone('elegir_vaso', 'Elegir vaso', 'Elige el vaso que beberás, sin beberlo aún.', { vaso: z.int().min(1).max(3) }, pide('vaso'));
  pone('beber', 'Beber', 'Bebe el vaso y pasa las animaciones hasta la siguiente decisión.', { vaso: z.int().min(1).max(3) }, pide('beber'));
  pone('elegir_respuesta', 'Responder', 'Elige una de las opciones o botones que muestra el juego.', { texto: z.string().describe('El texto exacto de la opción') }, pide('elegir'));
  pone('ir_a', 'Ir a un objeto del bar', 'Camina hasta un objeto de ver_partida y lo usa. En un alma, la enseña y espera a alma_beber.', { id: z.int() }, pide('bar'));
  pone('alma_beber', 'Beber o rechazar un alma', 'Responde al alma que está delante.', { beber: z.boolean() }, pide('alma'));
  pone('varias', 'Varias acciones seguidas', 'Hace varias acciones en una sola petición y para en la primera que no se pueda.', {
    acciones: z.array(z.object({
      orden: z.enum(['botellas', 'truco', 'carta', 'vaso', 'beber', 'elegir', 'descartar', 'alma', 'bar', 'continuar']),
      con: z.record(z.string(), z.unknown()).default({}).describe('Lo mismo que pide la herramienta de esa acción'),
    })).min(1).max(12),
  }, pide('seguidas'));

  pone('catalogo', 'Catálogo del juego', 'Todas las cartas, almas y licores que trae la versión instalada, leídos del juego.', { buscar: z.string().optional().describe('Parte del nombre o del efecto') }, async ({ buscar }) => {
    const todo = await puerta.pedir('catalogo', {});
    if (!buscar) return Object.fromEntries(Object.entries(todo).map(([k, v]) => [k, Array.isArray(v) ? v.map((x) => ({ nombre: x.nombre, hace: x.hace, cuesta: x.cuesta, tienes: x.tienes })) : v]));
    const q = buscar.toLowerCase();
    return Object.fromEntries(Object.entries(todo).filter(([, v]) => Array.isArray(v)).map(([k, v]) => [k, v.filter((x) => JSON.stringify(x).toLowerCase().includes(q))]).filter(([, v]) => v.length));
  }, { readOnlyHint: true });
  pone('ver_logros', 'Ver logros', 'Los logros tal como los lleva el juego: cuáles hay, cuáles faltan y sus contadores. Solo mira.', {}, async () => {
    const r = await puerta.pedir('logros', {});
    const si = r.logros.filter((x) => x.conseguido);
    return { conseguidos: si.length, de: r.logros.length, faltan: r.logros.filter((x) => !x.conseguido).map(({ nombre, pista }) => ({ nombre, pista })), hechos: si.map((x) => x.nombre), cuentas: r.cuentas, desactivados: r.desactivados };
  }, { readOnlyHint: true });
  pone('guia', 'Guía de juego', 'Lo aprendido para ganar, sacar los finales y los logros. Marca qué está comprobado jugando y qué viene de guías.', { tema: z.enum(temas) }, async ({ tema }) => ({ tema, texto: guia[tema] }), { readOnlyHint: true });
  pone('ajustes', 'Ajustes del mod', 'Velocidad de las animaciones, imagen ligera para equipos lentos y cuidado de las velas.', {
    velocidad: z.int().min(1).max(4).optional().describe('1 es la del juego'),
    imagen_ligera: z.boolean().optional().describe('Baja la calidad gráfica y pone el juego en una ventana pequeña, para que el mod juegue de fondo sin cargar el equipo. Por defecto se usan los gráficos del jugador; false devuelve lo de antes'),
    graficos_maximos: z.boolean().optional().describe('Pone todos los gráficos al máximo mientras juega el mod, para mirar la partida. false devuelve los del jugador. No cambia los ajustes guardados'),
    graficos_automaticos: z.boolean().optional().describe('Encendido de serie: si el juego baja de 10 fotogramas por segundo mientras juega el mod, aligera la imagen y la devuelve al acabar. false la deja siempre como la tenga el jugador'),
    adelanta: z.boolean().optional().describe('Pasar deprisa las escenas de las cartas; false si el juego se para'),
    cuidar_velas: z.boolean().optional().describe('Si se va a perder la ronda, cierra el juego para no gastar la vela. Apagado de serie'),
  }, pide('ajustes'));

  pone('recargar_ronda', 'Recargar la ronda', 'Vuelve a cargar la escena si el juego se queda parado a media ronda, sin cerrarlo. La ronda empieza de nuevo desde lo guardado.', {}, () => puerta.pedir('recargar', {}, 60_000));
  pone('abrir_juego', 'Abrir el juego', 'Abre el juego con Steam si está cerrado. Tarda cerca de un minuto; después usa continuar.', {}, async () => {
    if (await juego.abierto()) return { abierto: true };
    puerta.larga = null; await juego.abrir(); return { abriendo: true, luego: 'Espera a que cargue y usa ver_partida y continuar.' };
  });
  pone('reiniciar_juego', 'Reiniciar el juego trabado', 'Cierra el juego a la fuerza y lo abre otra vez. Solo si no responde o lo pide el jugador: la ronda a medias empieza de nuevo.', {
    confirmado: z.literal(true).describe('El jugador lo ha pedido o el juego no responde'),
  }, async () => {
    if (await juego.abierto() && !await juego.cerrar()) throw new Error('No se ha podido cerrar el juego. Ciérralo desde el Administrador de tareas.');
    puerta.larga = null; await juego.abrir(); return { abriendo: true, luego: 'Espera a que cargue y usa ver_partida y continuar.' };
  }, { destructiveHint: true });
  pone('partida_nueva', 'Empezar una partida nueva', 'Desde el título, borra el avance de las rondas y empieza de cero. El juego conserva nivel, monedas y logros.', {
    confirmado: z.literal(true).describe('El jugador ha dicho que sí a perder la partida actual'),
  }, () => puerta.pedir('partida_nueva', {}, 90_000), { destructiveHint: true });
  return s;
}
module.exports = { crearServidor };
