// Habla con el mod: deja la orden en un archivo y espera la respuesta en otro.
'use strict';
const fs = require('node:fs/promises');
const { join } = require('node:path');
const { homedir } = require('node:os');

/** El juego contestó que no puede. */
class NoSePuede extends Error {}
/** La orden salió, pero no se sabe si se cumplió. */
class NoSeSabe extends Error {}

const carpeta = () => process.env.PUKEY_BUZON ??
  join(process.env.LOCALAPPDATA ?? join(homedir(), 'AppData', 'Local'), 'PUKEY_GODDESS_SHOT_TRICK', 'EnjeMcp');
const espera = (ms) => new Promise((listo) => setTimeout(listo, ms));

class Puerta {
  #carpeta; #ultima = 0; #cola = Promise.resolve();
  /** La orden larga (jugar sola) que aún no ha acabado. */
  larga = null;
  constructor(donde = carpeta()) { this.#carpeta = donde; }

  /** Las órdenes van de una en una: hay un solo archivo para ellas. */
  enCola(f) { const r = this.#cola.then(f, f); this.#cola = r.catch(() => undefined); return r; }

  async leer() {
    const texto = await fs.readFile(join(this.#carpeta, 'respuesta.json'), 'utf8').catch(() => null);
    if (!texto) return null;
    try { return JSON.parse(texto); } catch { return null; }
  }

  async dejar(orden, con = {}) {
    await fs.access(this.#carpeta).catch(() => { throw new NoSePuede('El mod no está instalado o el juego no se ha abierto nunca con él.'); });
    // El número parte de la hora para que no se repita al reiniciar la extensión.
    const n = this.#ultima = Math.max(Date.now(), this.#ultima + 1);
    const ruta = join(this.#carpeta, 'orden.json');
    await fs.writeFile(`${ruta}.nueva`, JSON.stringify({ n, orden, con }));
    await fs.rename(`${ruta}.nueva`, ruta);
    return n;
  }

  /** Espera la respuesta a `n`. Con `larga`, vale también un avance al cumplirse el plazo. */
  async aguardar(n, plazo) {
    const fin = Date.now() + plazo; let avance = null;
    for (;;) {
      const r = await this.leer();
      if (r?.n === n) {
        if (r.no !== undefined) throw new (r.dudoso ? NoSeSabe : NoSePuede)(r.no);
        if (!r.sigue) return { hecho: true, da: r.da };
        avance = r.da;
      }
      if (Date.now() > fin) return { hecho: false, da: avance };
      await espera(40);
    }
  }

  /** ¿Sigue el mod con la orden larga? Si el juego se cerró o se recargó a medias, ya no: se olvida. */
  async #viva() {
    const r = await this.aguardar(await this.dejar('version'), 8_000);
    if (!r.hecho) throw new NoSeSabe('El juego no contesta. Puede estar cerrado, en pausa de carga o suspendido: ábrelo y prueba otra vez.');
    if (r.da?.jugando === false) this.larga = null;
    return this.larga !== null;
  }

  /** Una orden corta. */
  pedir(orden, con, plazo = 45_000) {
    return this.enCola(async () => {
      if (this.larga && !['ajustes', 'estado', 'version', 'logros'].includes(orden)) await this.#viva();
      if (this.larga && !['parar', 'ajustes', 'estado', 'version', 'logros'].includes(orden)) {
        throw new NoSePuede('El mod está jugando solo. Usa ver_avance para seguirlo o parar para detenerlo.');
      }
      const r = await this.aguardar(await this.dejar(orden, con), plazo);
      if (!r.hecho) throw new NoSeSabe('El juego no ha contestado a tiempo. Puede estar cerrado o cargando: mira ver_partida antes de repetir la orden.');
      return r.da;
    });
  }

  /** Empieza a jugar sola y cuenta lo que lleve al cumplirse el plazo. */
  jugar(orden, con, plazo) {
    return this.enCola(async () => {
      if (this.larga && await this.#viva()) throw new NoSePuede('El mod ya está jugando solo. Usa ver_avance o parar.');
      this.larga = await this.dejar(orden, con);
      return this.#seguir(plazo);
    });
  }

  avance(plazo) {
    return this.enCola(async () => {
      if (!this.larga) throw new NoSePuede('El mod no está jugando solo.');
      return this.#seguir(plazo);
    });
  }

  async #seguir(plazo) {
    try {
      const r = await this.aguardar(this.larga, plazo);
      if (r.hecho) this.larga = null;
      else if (!r.da && !await this.#viva()) {
        const estado = await this.aguardar(await this.dejar('estado'), 8_000);
        return { sigue: false, aviso: 'El mod ya no estaba jugando: acabó o el juego se reinició. Así está la partida.', estado: estado.da };
      }
      return { sigue: !r.hecho, ...(r.da ?? {}) };
    } catch (motivo) { this.larga = null; throw motivo; }
  }
}
module.exports = { Puerta, NoSePuede, NoSeSabe };
