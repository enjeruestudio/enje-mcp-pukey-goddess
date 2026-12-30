// Lo aprendido. Cada dato dice si se ha visto en el juego o viene de guías de internet.
'use strict';
const guia = {
  basico: `Comprobado en el juego:
- Gana quien no llegue a su límite. Cada turno salen tres botellas, se barajan tapadas, eliges un vaso y Femme bebe otro.
- Agua -3; Hellmouth, Lucifabsinthe, Belphemead y Asmoretto 1; Helltequila, Satavodka, Mamontreau, Leviavit y Beelzebourbon 5; HellSpirytus 9.
- El primer cambio de botellas del turno es gratis. Buen reparto: una fuerte y dos de 1, con Chequeo en la mano.
- Las monedas se paran en 999: lo que sobre conviene gastarlo en cambios.
- Femme propone un truco cada tres de progreso. Cambiarlo cuesta siempre lo mismo según el truco: 100 (Doble, Triple, Muerte súbita, Caótico), 200 (Impuesto, Restricción, Niebla mental, Armagedón, Edicto, Resaca, Astatequila) o 300 (Juicio final, Bendición de Femme); en pareja, la suma menos un 30 %.
- Caben siete cartas, hasta nueve con las almas que lo suben; más allá, el juego obliga a descartar.
- Subir el límite es lo que más ayuda: almas virtuosas +5, compasiva +5, ebria +6 una ronda.
- Límites de Femme: 6, 12 y 18 en el nivel 1; 36, 42 y 48 en el nivel 2; 66, 72 y 78 en el nivel 3; 108 y 138 en las dos primeras del nivel 4.
- El nivel del personaje llega a 20.`,
  combinaciones: `Calculado con un simulador de 900 rondas por mano, no contado en el juego. Subida de la probabilidad de ganar:
- Sueltas: Rompevasos +15 %, Paraíso e Infierno +13 %, Chequeo +10 %, Bendición +6 %.
- Rompevasos con Paraíso e Infierno +27 %. Dos Rompevasos +25 %. Paraíso con Bendición +25 %. Chequeo con Rompevasos +25 %.
En el nivel 4, con límites 40 a 50 y 250 rondas por pareja, así que diferencias menores de un 4 % no dicen nada: lo mejor sigue siendo Chequeo o Paraíso con Rompevasos (+6 a +7 %); gastar juntas Dos manos y Campana del delirio empeora (-9 %).
Visto en el juego:
- Chequeo descubre un 5 con el truco Doble; Bendición sobre ese vaso y que lo beba Femme: subió 18 de golpe.
- Rompevasos: tú no bebes y Femme sí.
- Con Edicto del diablo, el agua sube a Femme.
- Si ya hay un 9 descubierto, usar Paraíso e Infierno en otro vaso tapado.`,
  cartas: `Comprobado en el juego: el licor especial da su carta a quien lo bebe.
Lucifabsinthe da Paraíso e Infierno; Belphemead, Campana del delirio; Satavodka, Rompevasos; Mamontreau, Bendición del diablo; Leviavit, Shot de reinicio; Beelzebourbon, Dopaje; Asmoretto, Beso vomitivo.
Chequeo pide 1 de ebriedad: con 0 no se puede usar.
Las cartas suben de nivel con tu ebriedad, cada 12 puntos más o menos. Lo que cambia, leído del juego:
- Chequeo: además enseña otro vaso al azar el 30, 60 o 90 % de las veces.
- Dos manos: 10, 25 o 50 % de que lo que subes quede en la mitad.
- Campana del delirio: falla 50, 30, 10 % y nunca. Bendición: multiplica por 2, 3, 4 y 5.
- Rompevasos: con nivel III da un Chequeo y con IV, dos.
- Dopaje: por cada vaso que bebas ese turno, un Hígado del diablo que quita 1, 2, 3 o 4 a cada vaso durante los dos turnos siguientes.
- Enfriamiento: quita 8 de ebriedad (10 con nivel IV) y baja el límite 3, 2, 1 y 1. En el simulador compensa con nivel III o IV.
Beso vomitivo: solo a 4 o menos de tu límite; carga a Femme lo que beben los dos. Tener más de uno no sirve.
Trucos de Femme del nivel 4, vistos en el juego:
- Bendición de Femme: si no bebes algo más fuerte que ella, tu límite baja 10. No usar Rompevasos ese turno.
- Astatequila: la ebriedad de Femme baja a la mitad y puede salir una botella de Astatequila con esa misma graduación. Aceptarlo pronto en la ronda, cuando todavía cabe beberla.
- Resaca: una carta de la mano pasa a ser Mala borrachera, que suma 1 a cada vaso durante dos turnos.`,
  llaves: `Comprobado en el juego:
- Tras ganar el nivel 1 aparece el Alma plateada en el espejo grande: da la Llave de plata y una carta más en la mano.
- Tras ganar el nivel 2 aparece el Alma dorada: da la Llave de oro. La pregunta de Femme sobre abrir o cerrar tu destino no cambia nada a la vista.
- Tercera victoria del nivel 3: Femme se duerme sobre la barra y hay que recoger las dos llaves que lleva; jugar_sola lo hace. Al volver a hablar con Femme salen «Quiero seguir», «Quiero abrir la puerta» y «Quiero cerrar el Infierno».
- El Alma de la lujuria I puede salir al azar en el bar desde que se tiene la nota de la primera noche en el cuarto. Cada alma II a V pide la anterior.
- Nivel 3: ganar pasándola por 10 o más abre la puerta tras la barra. Tras esa noche, comprar el Alma de la lujuria I, beber Asmoretto y ganar usando el Beso vomitivo da el Fragmento de la diosa.
- Comprobado entero: Alma de la lujuria I, jugar_sola con beso, ganar con el Beso vomitivo, recoger el Fragmento, hablar con Femme, «Quiero cerrar el Infierno», «Tragarse el dolor de la realidad» y «Estoy bien.». Empieza el nivel 4.
- Almas malditas: en el espejo del baño tras cada derrota con velas, a 10 monedas. Suben el límite 5, 8 y 12, y cada una da un cambio de botellas gratis más por turno.
- Tras una derrota se vuelve directo a la mesa, sin pasar por el bar: las demás almas solo salen ganando.
- El Alma de la lujuria I solo puede salir en el bar tras una victoria.`,
  finales: '', logros: '',
};
guia.finales = `Comprobado en el juego: tras un final sale una pantalla de resultado; con «Continuar» (orden continuar) la partida sigue donde estaba y se recuperan las 3 velas. Probar un final no cuesta la partida.
Según guías, salvo donde dice comprobado:
- PERDITION: perder sin velas.
- DARLING DIED: perder pasándose 10 o más con velas y subir la escalera del baño. Es al azar; comprobado en el juego: salió a la primera, y luego la partida sigue desde el baño.
- SELF-POLLUTION: bajar el propio límite a 0 con Enfriamiento.
- RIVEDER LE STELLE: ganar el nivel 3 con las dos llaves y menos de tres almas malditas, y pedir abrir la puerta.
- COCYTUS: lo mismo con las tres malditas. Comprobado: da el logro Estoy dentro.
- BEHOLD: pedir cerrar el Infierno sin fragmento, o con él temer el dolor.
- LUSSURIA: tercera noche en el cuarto de Femme.
- PANDORA'S BOX: mirar los tres cuadros en orden: cuarto de Femme, baño y, tras una victoria, junto a la armadura. Comprobado entero: da el logro LA CAJA DE PANDORA.
- GODDESS REGAINED: ganar el nivel 4 y cerrar el Infierno. Comprobado: se elige bebiendo el vaso con ese rótulo y luego «Está bien así»; con «Continuar» se vuelve al bar, antes de la última ronda.
- PARADISE LOST: ganar el nivel 4 y seguir brindando. Comprobado: esa partida se acaba, solo queda volver al título, y allí aparece «99 duelos en el Infierno».

99 duelos, comprobado al empezarlos: tu límite baja (15 con el personaje a nivel 20) y el de Femme empieza en 9; no hay velas; se venden almas entre duelos. Truco nuevo: HellSpirytus llena las botellas de 9 y 5.`;
guia.logros = `35 logros. Los 35 comprobados en el juego. Lo más difícil:
- 99: tres Bendiciones x4 sobre un vaso de graduación 5; pasarse de 99 vale (jugar_sola con vaso99).
- AUTOCONTAMINACIÓN: en la historia, llegar a límite 0 con Enfriamiento y beber un vaso (jugar_sola con limite0). Perder una ronda conserva el límite bajado; quedarse sin velas lo devuelve al principio. Mejor en una partida nueva.
Los demás:
- Los diez finales.
- Primer brindis, vencer a Femme, usar una carta, las dos llaves, llegar al nivel 4, empezar los 99 duelos.
- Beber en persona Agua, HellSpirytus, Astatequila, Lucifabsinthe, Belphemead, Asmoretto, Satavodka, Mamontreau, Leviavit y Beelzebourbon.
- Empezar en el baño tras perder, una noche, usar el Beso vomitivo, el Fragmento, la carta Mala borrachera, un vaso de graduación 99, quedarse en 0 monedas exactas y el conejo.
Orden útil: RIVEDER LE STELLE antes de reunir las tres malditas.`;
module.exports = { guia, temas: Object.keys(guia) };
