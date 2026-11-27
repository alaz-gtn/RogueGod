# RogueGod

Addon de mejoras para el pícaro en WoW Forever, de la familia de HunterGod y MageGod, con la misma ventana de opciones en amarillo de pícaro (#FFF468). Los comandos son `/roguegod` y `/picaro`. De momento hace esto:

- **Venenos en las armas.** Un aviso por cada arma sin veneno, o con pocos minutos o pocas cargas (3 minutos y 10 cargas por defecto), con su etiqueta MD/MI (MH/OH en inglés). Con un clic, fuera de combate, se pone el veneno: un botón seguro con `type=item` y `target-slot` 16 o 17, como lo hace `SecureTemplates.lua` de Forever. Cada mano lleva el veneno que elijas, o el último que le pusiste (lo aprende al ver el hechizo del veneno y qué arma se envenena), o si no Instantáneo en la derecha y Mortal en la izquierda. El clic usa el mejor rango que lleves para tu nivel. Los venenos se leen con `C_Item.GetWeaponEnchantInfo` (los temporales); si el juego lo esconde, vale lo último que dijo.
- **Venenos en las bolsas.** Un aviso cuando te quedan menos de 5 de los venenos que usas, fuera de combate.
- **Reactivos.** `Reagents.lua`, el archivo común de la familia (sin tocar), con sus iconos en la fila (`ReagentIcons.lua`): Polvo destellante para Desvanecerse (menos de 5) y Polvo cegador para Ceguera (menos de 3), solo de los hechizos que conoces y fuera de combate. Reagent Economy quita los que se compran (el destellante); el cegador lo fabricas. Un vendedor que tiene uno que te falta lo dice en el chat.
- **Hacer picadillo.** Una barra con lo que le queda. Forever esconde los bufos en combate, así que la dibuja el propio juego dentro de un contenedor de auras (`SetDurationBar` y `SetDurationText`, como ForeverAuras). Debajo, del mismo tamaño, hay un aviso rojo "¡Sin Hacer picadillo!": mientras el bufo está puesto, la barra lo tapa; cuando se acaba, asoma. Sale en combate, con un enemigo vivo seleccionado y, si no dices lo contrario, solo con puntos de combo para gastar.
- **Puntos de combo.** Cinco cuadrados bajo tu personaje que se llenan en amarillo y con cinco se vuelven naranjas con un brillo que respira. Si Forever esconde los puntos en combate, los cuadrados se encienden con curvas (`UnitPowerPercent` con una curva por punto), como la vida de la mascota en HunterGod.
- **Procs**, cada uno solo si tu build tiene su talento (las muestras también). Los IDs son los de los bufos, sacados de los tooltips de Forever, no los de los talentos:
  - Ghostly Strike (bufo 1329326, "tu siguiente Emboscada o Garrote no necesita sigilo", 7 s; el de esquiva, 14278, queda fuera porque sigue tras la Emboscada): niebla fantasmal a los dos lados.
  - Remorseless Attacks (14143, 20 s): una mira roja girando a tus pies.
  - Venom (1310703, 6 s tras Shank): gotas verdes cayendo a los lados (`tools/make_drops.py`).
  - Quick Getaway (1329282, 3 s tras Porrazo): una ráfaga corta a los pies, sin segundos.
  - Poised (1328826, sin final: dura hasta que lo gastas): una estrellita sobre la cabeza.
  Las texturas de niebla y mira son las de HunterGod (`tools/make_procs.py`) con otros colores.
- **Riposte.** No deja bufo: su icono sale en grande cuando `C_Spell.IsSpellUsable` dice que se puede lanzar (tras parar), en gris si falta energía. Es `Reactive.lua` de WarriorGod para el pícaro.
- **Death Mark.** El remate final de Sutileza de Forever: los segundos hasta que estalla tu marca sobre tu objetivo, en grande, con un brillo que respira. Solo tu marca (`HARMFUL|PLAYER`). Sale cuando aprendes el talento.
- **Barras de golpe.** Las de HunterGod: mano derecha, mano izquierda y arrojadiza, con `PLAYER_SWING`.
- **Cooldowns gordos que vuelven.** El aviso de Traslación de MageGod para Desvanecerse, Evasión, Sprint, Ceguera, Sangre fría, Subidón de adrenalina, Aluvión de acero, Preparation, Premeditation y Patada (Shank solo si lo marcas), una opción por cada uno y solo los que conoces. No salta por la reutilización global.
- **Tus efectos en el objetivo.** Iconos pequeños con marquito negro a la izquierda de su placa: Rupture, Garrote, Expose Armor, Hemorrhage, Kidney Shot, Cheap Shot, Gouge, Ceguera, Porrazo y Veneno mortal (con sus cargas). Un contenedor de auras por efecto en "target" con `HARMFUL|PLAYER`; el juego escribe los segundos (`SetDurationText`) y las cargas (`SetApplicationCount`). Solo lo que conoces, una opción por cada uno. Orden fijo: el que no está deja su hueco. Sin placa, en un sitio que mueves.
- **Patada lista.** Mientras el objetivo lanza o canaliza, con Patada fuera de reutilización, con energía y cuerpo a cuerpo, su icono brilla a la derecha de su placa. Que lance se sabe aunque `UnitCastingInfo` sea secreto (un nombre secreto sigue siendo un nombre); si se puede interrumpir puede ser secreto, y entonces sale igual.
- **Enemigo en combate** (1.2.0, idea de kandar, de la hermandad, para PvP): las espadas de combate del juego arriba a la derecha de la placa del objetivo mientras está en combate; sin ellas, Desvanecerse y Sigilo aún pueden llevarte a un Porrazo. Por defecto solo jugadores enemigos. `UnitAffectingCombat` no está marcado como secreto en la documentación de Forever; si llegara escondido, lo decide el juego con `SetAlphaFromBoolean`.
- **Postura o forma:** el pícaro no tiene; no hay aviso.
- **Escudos.** La barra de MageGod con su tabla `SHIELDS` completa: cualquier escudo que te caiga, cada uno de su color. El pícaro no tiene escudos propios en Forever; los que le pueden caer son las pociones de protección (fuego, escarcha, naturaleza, sombras, arcano y sagrado) y el Palabra de poder: escudo de un sacerdote, que se reconoce por su nombre en cuanto el juego deja leer tus bufos (fuera de combate).
- **Equipo, bolsas y grupo.** `Repair.lua` y `GroupBuffs.lua`, comunes de la familia (sin tocar), con sus iconos en la fila (`CommonIcons.lua`): equipo por debajo del 25 % y bolsas con 2 huecos o menos (los dos se cambian en las opciones), y una línea en el chat en un vendedor que repara. Los bufos de grupo no salen nunca en el pícaro, que no tiene ninguno; están conectados con su clic (`type=spell`, `spell`, `unit`) como en el resto de la familia.
- **Rastreo de recolección.** `Gathering.lua`, el archivo común de la familia, con su icono en la fila (`GatherIcon.lua`): con Herboristería o Minería y sin su rastreo, fuera de mazmorras, y un clic lo pone.
- **Distancia y agro.** "Cuerpo a cuerpo" (el objeto de 5 m, o Golpe siniestro solo si el objetivo está cerca: en Forever los hechizos cuerpo a cuerpo dicen "a tiro" desde lejos), cerca (10 m: Ceguera), a tiro de Lanzar (30 m) o fuera; y el aviso de agro en grupo.
- **Reinicio de talentos.** `Respec.lua`, común de la familia como `Gathering.lua`, `Reagents.lua`, `GroupBuffs.lua` y `Repair.lua`: copias exactas de los de MageGod, que no se editan aquí.

## Carpetas

- `RogueGod/`: el addon tal como se instala en `_forever_\Interface\AddOns`. En este PC esa carpeta es una unión (junction) a esta, así que los cambios llegan al juego sin copiar nada: con `/reload` basta, salvo los archivos nuevos, que piden reiniciar el juego.
- `tools/`: `test_addon.py` (pruebas con lupa), `make_procs.py` (las texturas de los procs, la de HunterGod) y `make_drops.py` (las gotas de Venom; las dos necesitan pillow), `build_zip.py` (el zip) y `publish.py` (la subida a CurseForge). El logo y el icono salen de `ClassGods/make_logos.py`.
- `curseforge/`: el logo, la descripción de la página y las notas de cada versión.
- `release/`: los zips, que no van al repositorio.

## Probar

`python -I tools/test_addon.py RogueGod enUS` y lo mismo con `esES`.

## Sacar una versión nueva

1. Cambia `## Version:` en `RogueGod/RogueGod.toc` y añade su entrada en `curseforge/changelog.md`.
2. Pasa las pruebas en los dos idiomas.
3. Haz commit, crea la etiqueta `v<versión>` y súbela (`git push origin main v<versión>`). GitHub Actions (`.github/workflows/release.yml`) prueba el addon y lo sube a CurseForge con su nota de cambios (`tools/publish.py`, con la clave de CurseForge en el secreto `CF_API_KEY` del repositorio y el proyecto, 1832581, en `## X-Curse-Project-ID` del TOC). Para ver el zip sin subirlo: `python -I tools/build_zip.py` o `python -I tools/publish.py --dry-run`.

La descripción de la página de CurseForge (`curseforge/description.md`) no la sube `publish.py`: se pega a mano.

## En Forever

- En combate son secretos los bufos, los tiempos de reutilización y quizá la energía y los puntos de combo. Lo que va en combate lo dibuja el propio juego (contenedores de auras, curvas).
- El registro de combate está cerrado a los addons: por eso no hay aviso de Riposte, que no es un bufo sino un hechizo que se activa tras parar un golpe.
- Sin probar en el juego (1.0.0): el clic de los venenos, la barra de Hacer picadillo con `SetDurationBar`, el filtro `HARMFUL|PLAYER` de Death Mark, si los puntos de combo son secretos en combate y si `UnitPowerPercent` los da sobre tu objetivo, los IDs de los bufos de Venom, Quick Getaway y Poised, y que `IsSpellUsable` responda en combate para Riposte.
