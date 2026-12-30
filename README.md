# ENJE MCP para Pukey Goddess

**Una IA que juega contigo a [PUKEY GODDESS SHOT TRICK](https://store.steampowered.com/app/4150720), sin ver los vasos tapados.**

Autor: **ENJERUNIEH** · Windows · Versión 1.0.4 · [English below](#english)

Conecta Claude con tu partida. Puede aconsejarte la mejor jugada, jugar unos turnos o llevar rondas enteras.

[![Vídeo: una IA juega a Pukey Goddess y gana la ronda](docs/miniatura.jpg)](https://youtu.be/JpfK_i9LEDE)

**[▶ Míralo ganar una ronda en 1 minuto](https://youtu.be/JpfK_i9LEDE)**

## Qué hace

- **Juega rondas completas:** elige botellas, cartas y vasos, y responde a los trucos de Femme.
- **Calcula cada jugada:** compara las combinaciones de tu mano y te dice cuál da más posibilidades.
- **Se ocupa del bar:** compra almas, recoge las notas de los conejos y mira los cuadros.
- **Ayuda con los logros:** en las pruebas del autor se consiguieron los 35 de 35 con el mod puesto.
- **Acelera las animaciones** y tiene una imagen ligera para que juegue de fondo.
- **Juega limpio:** un vaso tapado también lo está para la IA. No pulsa «Borrar datos guardados». Para ir más rápido, sí salta junto a los objetos del bar en vez de andar.

## Instalación

**Antes de empezar, copia tu partida.** Está en `C:\Users\TU USUARIO\AppData\LocalLow\AllianceArts\PUKEY_GODDESS_SHOT_TRICK`.

1. **UE4SS.** Con el juego cerrado, descarga la [versión experimental 4](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/experimental-latest) y descomprímela en `PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64`. Para llegar: en Steam, clic derecho en el juego → Administrar → Ver archivos locales.
2. **El mod.** Descarga el archivo `enje-mcp-pukey-mod-….zip` de [Releases](../../releases/latest) y copia la carpeta `EnjeMCP` en `PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64\ue4ss\Mods`.
3. **La extensión.** Descarga el archivo que acaba en `.mcpb`, ábrelo con doble clic y acepta la instalación en Claude Desktop.
4. **A jugar.** Abre el juego, entra en tu partida y pide algo a Claude.

## Qué puedes pedirle

- «Mira mi partida de Pukey y aconséjame.»
- «Juega esta ronda por mí.»
- «Juega dos turnos y explícame por qué elegiste eso.»
- «¿Qué logros me faltan?»
- «Pon la imagen ligera y velocidad 4.»
- «Para.»

## Si algo falla

| Qué pasa | Qué hacer |
|---|---|
| «El juego no ha contestado a tiempo» | Mira que el juego esté abierto y que `EnjeMCP` esté en su carpeta |
| Se queda quieto al barajar | Pide «recarga la ronda»: vuelve al principio de esa ronda |
| Va lento | Pide «pon la imagen ligera» |
| Dejó de funcionar tras una actualización del juego | Abre un [aviso](../../issues) con la versión del juego |

Para quitarlo, borra la carpeta `EnjeMCP` y quita la extensión en los ajustes de Claude Desktop.

## Privacidad

El mod y la extensión se hablan con archivos dentro de tu equipo, en `AppData\Local\PUKEY_GODDESS_SHOT_TRICK\EnjeMcp`. No abren puertos ni envían datos por su cuenta. Lo que la IA lee de la partida pasa por Claude, como el resto de la conversación.

## Apoyar el proyecto

El MCP es gratis y completo para todo el mundo. Si te gustó, puedes invitar a un trago al autor:

**[☕ Apóyame en Ko-fi](https://ko-fi.com/enjerunieh)**

Donar no desbloquea nada: ni funciones, ni versiones antes de tiempo.

## Licencia

[PolyForm Noncommercial 1.0.0](LICENSE): puedes usarlo, cambiarlo y compartirlo sin fines comerciales, conservando el aviso de autoría.

Proyecto de aficionado, sin relación con los creadores del juego ni con Anthropic. No incluye archivos del juego ni UE4SS. El código se escribió con ayuda de Claude.

---

## English

**[▶ Watch it win a round (1 min)](https://youtu.be/JpfK_i9LEDE)**

An MCP server and UE4SS mod that lets Claude play **PUKEY GODDESS SHOT TRICK** with you on Windows: advice, single turns or whole rounds. The AI only sees what a player sees, so covered glasses stay covered. Tool texts are in Spanish; you can talk to Claude in any language.

1. Back up your save (`AppData\LocalLow\AllianceArts\PUKEY_GODDESS_SHOT_TRICK`).
2. With the game closed, extract [UE4SS experimental v4](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/experimental-latest) into `PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64`.
3. Copy the `EnjeMCP` folder from the mod zip into `Win64\ue4ss\Mods`.
4. Open the `.mcpb` file with Claude Desktop, start the game and ask Claude to look at your game.

If you enjoy it, you can [support me on Ko-fi](https://ko-fi.com/enjerunieh). Donations unlock nothing: everyone gets the full version.

Free for noncommercial use. Unofficial fan project, not affiliated with the game's developers or Anthropic.
