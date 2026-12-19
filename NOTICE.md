# Atribución y origen de los datos

LevelingBiS se distribuye bajo **AGPL-3.0** (ver `LICENSE`).

## Por qué AGPL

Los archivos `LevelingBiS/Data_*.lua` no están escritos a mano: los genera
`tools/build_data.py` a partir de la base de datos de
[AzerothCore](https://github.com/azerothcore/azerothcore-wotlk), que se distribuye
bajo AGPL-3.0. Al ser datos derivados de ese proyecto, este addon adopta la misma
licencia.

De AzerothCore salen:

- recompensas de misiones, con su nivel, objetivos, quién las da y quién las recibe
- tablas de botín de criaturas y sus probabilidades
- listas de vendedores
- posiciones de los NPCs en el mundo

## Datos del cliente de World of Warcraft

Las coordenadas de los pines se calculan con `WorldMapArea.dbc`, un archivo que
viene dentro del cliente de World of Warcraft y es propiedad de Blizzard
Entertainment.

**Ese archivo no se incluye en este repositorio ni en el addon publicado.** Quien
quiera regenerar los datos tiene que extraerlo de su propia copia del juego; el
`README.md` explica cómo. Lo único que se distribuye son las coordenadas ya
calculadas, dentro de `Data_Meta.lua`.

## Marcas registradas

World of Warcraft y Wrath of the Lich King son marcas registradas de Blizzard
Entertainment, Inc. Este addon no está afiliado, respaldado ni patrocinado por
Blizzard Entertainment.

## Agradecimientos

- [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk), por la base de
  datos que hace posible todo esto.
- La comunidad de servidores privados de 3.3.5a, que mantiene viva esta versión del
  juego dieciséis años después.
