# LevelingBiS - WotLK 3.3.5a

![LevelingBiS](media/banner-1280x400.png)


Addon para **World of Warcraft 3.3.5a (WotLK)** que recomienda el mejor equipo que
podés conseguir **a tu nivel actual**, en lugar del BiS de nivel 80.

Clases soportadas: **las 10**, con 32 specs en total (guerrero, paladín, cazador,
pícaro, sacerdote, caballero de la muerte, chamán, mago, brujo y druida).
Feral de druida va separado en gato y oso, y el caballero de la muerte tiene una
spec de tanque aparte, porque en 3.3.5a cualquiera de sus tres ramas tanquea.

Los pesos de stats de cada spec salen de las prioridades conocidas de WotLK y
son un punto de partida: nadie jugó las 32 para afinarlos. El botón "Pesos" los
deja cambiar en el momento.

## Instalar

Copiá la carpeta `LevelingBiS/` en `World of Warcraft\Interface\AddOns\` y abrí el
addon con `/lbis` o con el botón del minimapa. Ver `LevelingBiS/LEEME.txt` para los
comandos y el detalle de la ventana.

## Qué recomienda

Solo items que podés conseguir y equipar al nivel elegido, agrupados por fuente:

- **Misiones**: filtradas por raza, bando y clase.
- **Jefes de mazmorra**: con la probabilidad real de drop. El trash de mazmorra
  queda afuera a propósito; de una mazmorra interesan las misiones y los jefes.
- **Mundo / BoE**: con el rango de nivel de los mobs que los sueltan, y el mejor
  mob de cada zona para que el filtro por zona sirva.
- **Cofres** del mundo.
- **Profesiones**: qué profesión y qué nivel de habilidad pide, y si lo podés
  craftear vos. Cubre las recetas que existen como objeto ("Patrón: ..."); las
  que enseña un maestro no están en la base del servidor y quedan afuera.
- **Mobs sin ubicación registrada**: muchos mobs los invoca un script y no
  figuran en la tabla de apariciones. El item igual cae, así que se muestra con
  el nombre del mob y el aviso de que no se puede marcar en el mapa.
- **Vendedores** que cobran con oro: filtrados por bando.

Los drops muy raros están en los datos pero no se muestran por defecto: el
filtro arranca en 0,2%. Con `/lbis probmundo 0` aparecen todos, incluso cosas
como Colmillo Oscuro, que cae al 0,04%.

El selector "Mirar adelante" (+0 a +10) agrega lo que se desbloquea en los
próximos niveles, marcado con el nivel que pide.

## Cómo se usa

El botón **?** de la barra de título abre un panel con todo: qué significa cada
columna, de dónde sale cada fuente, los filtros, la lista de deseos, los pines
del mapa y los 33 comandos. Se abre solo la primera vez que arrancás el addon.
También con `/lbis ayuda`.

## Estructura

```
LevelingBiS/        el addon (esto es lo que va en AddOns)
  Core.lua          namespace, opciones guardadas
  Weights.lua       pesos de stats por spec  <- editá acá para ajustar el scoring
  Engine.lua        scoring, filtros de nivel y fuentes
  UI.lua            interfaz, comandos, tooltips
  Data_*.lua        generados: NO editar a mano
tools/              scripts que generan Data_*.lua
```

## Regenerar los datos

Los `Data_*.lua` salen de la base de datos de AzerothCore. No están versionados como
fuente: se regeneran así (hace falta Python 3 y git).

```bash
# 1. Traer solo los SQL de la base de mundo (~435 MB)
git clone --depth 1 --filter=blob:none --sparse \
    https://github.com/azerothcore/azerothcore-wotlk.git ac-data
cd ac-data && git sparse-checkout set data/sql/base/db_world data/sql/updates/db_world && cd ..

# 2. Volcarlos a SQLite (unos minutos)
python3 tools/load_db.py ac-data/data/sql/base/db_world \
                         ac-data/data/sql/updates/db_world ac.sqlite

# 3. Pines en el mapa (opcional pero recomendado): hace falta WorldMapArea.dbc
#    de TU cliente de WoW. Está dentro de Data/<idioma>/locale-<idioma>.MPQ, en la
#    carpeta DBFilesClient. Se saca con un editor de MPQ (por ejemplo Ladik's MPQ
#    Editor), con "Detect patch files and strip patch header" activado.
python3 tools/readdbc.py WorldMapArea.dbc      # genera wma.json junto al script
cp wma.json .                                  # build_data.py lo busca en el directorio actual

# 4. Generar los Data_*.lua
python3 tools/build_data.py ac.sqlite LevelingBiS/
```

Sin `wma.json` el addon funciona igual, pero sin pines en el mapa.

Si cambia la cantidad de archivos `Data_Items_NN.lua`, actualizá la lista en
`LevelingBiS/LevelingBiS.toc`.

## Probar sin entrar al juego

`tools/test_addon.py` carga el addon en un intérprete de Lua 5.1 con una API de WoW
simulada, y recorre slots, filtros, menús y comandos buscando errores.

```bash
pip install lupa
python3 tools/test_addon.py LevelingBiS
```

`tools/dump_ui.py` vuelca el estado de la interfaz a JSON, para revisar el diseño
fuera del cliente.

## Ajustar las recomendaciones

Los pesos de stats están en `LevelingBiS/Weights.lua`, uno por spec. Son una
aproximación para subir de nivel, no fórmulas exactas. También se pueden cambiar
en el juego con `/lbis peso <stat> <valor>`, y el panel "Pesos" los muestra todos.

## Limitaciones conocidas

- Los datos son de AzerothCore estándar: un servidor con items o drops modificados
  puede diferir.
- Sin crafteo (la relación receta -> item vive en `Spell.dbc` y
  `SkillLineAbility.dbc`, archivos del cliente), sin bandas y sin PvP.
- Los items con stats aleatorios ("de la X") se evalúan con sus stats base.
- Titan's Grip, procs y bonus de set no se evalúan.
- Cabeza, cuello y abalorios aparecen casi vacíos antes del nivel 30: es correcto,
  en vanilla casi no existen esos items a nivel bajo.

## Datos de origen

Los `Data_*.lua` derivan de la base de datos de
[AzerothCore](https://github.com/azerothcore/azerothcore-wotlk), que se distribuye
bajo **AGPL-3.0**. Las posiciones de los pines derivan de `WorldMapArea.dbc`, que es un
archivo del cliente de Blizzard y por eso no se incluye en este repositorio: cada uno
extrae el suyo. Si vas a publicar el addon, revisá qué implica todo esto para los datos
derivados y dejá la atribución correspondiente.

## Licencia

AGPL-3.0, ver [`LICENSE`](LICENSE). Los datos derivan de AzerothCore, que usa la
misma licencia; las coordenadas de los pines se calculan con un archivo del cliente
que no se distribuye. El detalle está en [`NOTICE.md`](NOTICE.md).

Para publicar el addon hay textos listos en [`PUBLICAR.md`](PUBLICAR.md).
