# Material para publicar

Textos listos para copiar y pegar en Warperia, WoWInterface o donde subas el addon.
Al final está la lista de capturas a sacar.

---

## Nombre

**LevelingBiS - WotLK 3.3.5a**

Categorías sugeridas: *Quests & Leveling*, *Map & Minimap*, *Tooltip*.

---

## Descripción corta (una línea)

**ES:** El mejor equipo que podés conseguir *a tu nivel*, no el BiS de nivel 80.

**EN:** The best gear you can actually get *at your level*, not the level 80 BiS.

---

## Descripción larga — español

Los addons de BiS te muestran el equipo de nivel 80. Si estás subiendo de nivel,
eso no te sirve: te manda a buscar cosas que no podés conseguir todavía.

LevelingBiS hace lo contrario. Mira tu clase, tu spec y tu nivel, y te dice qué
podés conseguir **ahora**, de dónde sale y cuánto mejora lo que llevás puesto.

### Qué hace

- **Solo lo alcanzable.** Misiones cuyo nivel mínimo ya alcanzaste, mazmorras a las
  que podés entrar, drops del mundo e items BoE, y vendedores que cobran con oro.
  13.306 items con fuente conocida, para las 10 clases.
- **Mirar adelante.** Un selector de +0 a +10 niveles: si estás en 20 y ponés +5,
  además de lo de ahora ves lo que se desbloquea hasta el 25, marcado con su nivel.
- **Filtro por zona.** "¿Estoy en Zul'Drak, qué saco acá?" Detecta tu zona sola o la
  elegís de un menú por continente.
- **Filtro por tipo de armadura.** Por defecto placas desde nivel 40 y malla antes,
  porque guerreros y paladines no pueden usar placas antes del 40. Capas, escudos,
  joyas y armas nunca se filtran.
- **Pines en el mapa.** 1.959 NPCs y cofres con posición exacta: quienes dan y reciben
  misiones, vendedores y mobs con nombre.
- **Cadena de misiones.** Si el item sale de una misión que tiene previas, te
  muestra la cadena entera, en verde las que ya hiciste y en naranja las que faltan.
  Las misiones que ya completaste se ocultan, porque esa recompensa ya no se puede
  conseguir.
- **Marcas sobre los items.** En las bolsas, en las recompensas de misión, en el
  vendedor y en el botín aparece cuánto mejora cada cosa (+18% en verde). Y cuando
  una misión te deja elegir, te dice cuál conviene, comparando por puntos ganados y
  no por porcentaje, que es lo que engaña cuando las piezas son de slots distintos.
- **Mi lista.** Marcás un item por slot y queda en un panel flotante con dónde
  conseguirlo, que sigue en pantalla aunque cierres el addon. Se minimiza.
- **Qué tan bien equipado estás.** Una barra que compara lo que llevás contra lo
  mejor que podrías tener a tu nivel.
- **Pesos de stats editables.** Si no coincidís con el orden, cambiás cuánto vale
  cada stat para tu spec, desde la ventana o con un comando.

### Idiomas

Español e inglés, según el idioma de tu cliente. Los nombres de misiones, NPCs y
zonas salen traducidos.

### Clases

Las 10 clases, 32 specs. Feral de druida separado en gato y oso, y el
caballero de la muerte con una spec de tanque aparte.

### Lo que no hace

- No incluye crafteo, bandas ni PvP.
- Los items con stats aleatorios ("de la X") se evalúan con sus stats base.
- Titan's Grip, procs y bonus de set no se evalúan.
- Los datos salen de AzerothCore estándar: un servidor con items o drops muy
  modificados puede mostrar diferencias.

### Comandos

`/lbis` abre la ventana. `/lbis ayuda` lista todo lo demás.

---

## Descripción larga — inglés

BiS addons show you level 80 gear. While you are leveling that is useless: it sends
you after things you cannot get yet.

LevelingBiS does the opposite. It looks at your class, spec and level, and tells you
what you can get **right now**, where it comes from, and how much it beats what you
are wearing.

### What it does

- **Only what you can reach.** Quests whose minimum level you already meet, dungeons
  bosses you can reach, world and BoE drops, chests, professions and vendors that
  take gold. 13,306 items with a known source, for all 10 classes.
- **Look ahead.** A +0 to +10 selector: at level 20 with +5 you also see what unlocks
  up to level 25, tagged with its level.
- **Zone filter.** "I'm in Zul'Drak, what can I get here?" It detects your zone, or
  you pick one from a menu grouped by continent.
- **Armor type filter.** By default it only suggests the armor your class should
  wear: plate from 40 for warriors, paladins and death knights, mail from 40 for
  hunters and shamans, leather for rogues and druids, cloth for the three casters.
  Cloaks, shields, jewelry and weapons are never filtered.
- **Map pins.** 1,959 NPCs and chests with exact positions: quest givers and turn-ins, vendors
  and named mobs.
- **Quest chains.** If an item comes from a quest with prerequisites, you see the
  whole chain, green for the ones you did and orange for the ones you still need.
  Quests you already completed are hidden, because that reward is gone.
- **Upgrade tags on items.** In your bags, on quest rewards, at vendors and on loot,
  each item shows how much it improves your gear (+18% in green). When a quest lets
  you choose, it tells you which to take, comparing by points gained rather than by
  percentage, which misleads when the pieces are for different slots.
- **My list.** Mark one item per slot and it stays in a floating panel with where to
  get it, visible even with the main window closed. It minimizes.
- **How geared you are.** A bar comparing your gear against the best you could have
  at your level.
- **Editable stat weights.** If you disagree with the ranking, change what each stat
  is worth for your spec, from the window or with a command.

### Languages

Spanish and English, following your client. Quest, NPC and zone names are localized.

### Classes

Warrior and paladin, all six specs. Others are not supported yet.

### What it does not do

- No crafting, raids or PvP.
- Random-stat items ("of the Bear") are scored with their base stats.
- Titan's Grip, procs and set bonuses are not evaluated.
- Data comes from stock AzerothCore: a server with heavily modified items or drops
  may differ.

### Commands

`/lbis` opens the window. `/lbis help` lists the rest.

---

## Licencia, para la ficha

AGPL-3.0. Los datos derivan de AzerothCore (AGPL-3.0); las coordenadas de los pines
se calculan con `WorldMapArea.dbc` del cliente, que no se distribuye. No afiliado a
Blizzard Entertainment. Ver `NOTICE.md`.

---

## Capturas: qué sacar

Estas hay que sacarlas en el juego. Con cuatro alcanza, y conviene que sean con un
personaje de nivel medio (30-50), que es cuando el addon luce mejor.

1. **La ventana principal.** `/lbis`, slot con varias opciones (pecho o piernas), las
   cuatro secciones visibles y la barra "Tu equipo: X%" arriba a la izquierda. Es la
   que va primera: tiene que mostrar las columnas de origen y los porcentajes.
2. **El panel de detalle con una cadena de misiones.** Elegí una fila de la sección
   Misión cuyo item venga de una cadena, para que se vea la línea de pasos en verde y
   naranja. Es lo que ningún otro addon de BiS hace.
3. **El mapa con pines.** Abrí el mapa del mundo con un item seleccionado y algo en
   tu lista, para que se vean el pin dorado y los azules. Si podés, con el tooltip de
   un pin abierto.
4. **Las marcas en las bolsas.** Abrí las bolsas con varios items que sean mejora,
   para que se vean los "+X%" verdes sobre los iconos.

Opcional, si querés una quinta: el filtro de zona puesto en tu zona actual, con la
lista ya filtrada.

Sacalas con la interfaz limpia (`Alt+Z` esconde el resto) y recortá el fondo que
sobre.
