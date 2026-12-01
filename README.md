# La noche del bosque · Mundo 1-1 (SGI – Práctica II-A)

Plataformas 2.5D en Godot 4.7. Reinterpreta el mundo 1-1 de *Super Mario Bros.* como un bosque de noche en el
que **la oscuridad es la mecánica central**: el personaje solo ve lo que alumbra su luz, que se va apagando. Usa los
modelos hechos en Blender por el grupo (`personaje.glb`, `Zorro.glb`, `Mapache.glb`, `bandera.glb`).

## Controles

| Tecla | Acción |
|---|---|
| ← → / A D | correr (velocidad constante) |
| Espacio / W / ↑ | saltar (mantener = salto más alto) |
| Esc / P | pausa |
| R | reiniciar |
| Enter | empezar / volver a jugar |

## La mecánica de la oscuridad

- Un **velo de oscuridad** (shader en pantalla) cubre el nivel. Cada fuente de luz abre un círculo de visión.
- **La luz del personaje se gasta** (4 % por segundo, unos 25 s con la carga completa) y su radio se encoge de 5 m a
  1,5 m. Si llega a 0 y pasan 4 s sin recargar, la oscuridad la atrapa y pierde una vida.
- **Luciérnagas** (+25 % de luz, +50 puntos): flotan por el nivel, brillan por sí mismas y sirven de guía.
- **Mariposas** de `personaje.glb` (luz al 100 %, 8 s de aura sin consumo, +500 puntos): en sitios difíciles.
- **Hogueras intermedias** (3): empiezan apagadas, con brasas. Al tocarlas se encienden, recargan la luz,
  iluminan una zona grande y son **puntos de control**: al morir se reaparece en la última encendida.
- **Los enemigos solo se ven dentro de una luz.** A oscuras desaparecen y solo se les ven los ojos rojos
  parpadeando cuando están cerca.
- **Meta: la bandera de la Universidad de Alicante.** Empieza abajo; al llegar el personaje se reproduce la animación
  `Subir` hecha en Blender y la tela ondea con un shader.

## Equivalencias con el 1-1 original

| Mario 1-1 | Nuestro nivel | Recurso |
|---|---|---|
| Mario | Personaje principal | `personaje.glb` → `Caminar` (rig + animaciones) |
| Goomba | Zorro (camina y cae por los bordes) | `Zorro.glb` → `FoxRig` |
| Koopa | Mapache (más rápido, no cae por los bordes) | `Mapache.glb` → `Control_mapache` |
| Tuberías | Troncos de pie | `Mapache.glb` → `Tronco` |
| Colinas | Arbustos | `Mapache.glb` → `arbusto` |
| Escaleras | Bloques de madera, árboles detrás del camino | textura `Wood059` + `arbol.glb` (árbol con modificadores aplicados) |
| Ladrillos / bloques ? | Bloques de tierra / bloques ? con moneda | — |
| Punto de control | Hogueras | `personaje.glb` → `hoguera` |
| Bandera + castillo | Bandera de la UA | `bandera.glb` (`Mastil`, `Tela`, acción `Subir`) |
| (nuevo) | Luciérnagas y mariposas | luciérnaga hecha en Godot; `personaje.glb` → `mariposa` |

## Estructura del proyecto

```
project.godot              Input Map, autoloads (Eventos, Iluminacion, Sonido), capas de física
escenas/
  main.tscn                Escena principal: entorno nocturno, luna, nivel, jugador, cámara, reloj, oscuridad, HUD
  jugador.tscn             CharacterBody3D + luz + timers de coyote time y buffer de salto
  enemigo_zorro.tscn       CharacterBody3D + Area3D "Zona" (pisotón/daño) + RayCast de bordes
  enemigo_mapache.tscn     igual, con otros parámetros
  hoguera.tscn             Punto de control: Area3D + modelo + luz + chispas + sonido de fuego
  bandera.tscn             Meta: Area3D + bandera de la UA + foco
  luciernaga.tscn          Recarga pequeña (modelada y animada en Godot)
  mariposa.tscn            Recarga grande (modelo y aleteo de personaje.glb)
  bloque_sorpresa.tscn     Bloque "?" que suelta una moneda
  oscuridad.tscn           Velo de oscuridad + ojos de los enemigos
  hud.tscn                 Marcador, barra de luz, vidas, avisos, paneles y fundido
scripts/
  juego.gd                 Estados de la partida, puntos, vidas, checkpoints, reaparición, récord
  eventos.gd               Bus de señales global
  iluminacion.gd           Registro de fuentes de luz y consulta "¿cuánta luz hay aquí?"
  oscuridad.gd             Proyecta las luces a pantalla para el shader; dibuja los ojos
  sonido.gd                Efectos y ambiente
  nivel.gd                 Construye el nivel desde el mapa de texto
  jugador.gd               Movimiento, salto inercial, luz/energía, muerte, reaparición, celebración
  pose_procedural.gd       SkeletonModifier3D: poses de salto y de muerte sobre la animación
  enemigo.gd               Patrulla, visibilidad según la luz, animación sincronizada, pisotón
  hoguera.gd / bandera.gd / recarga_luz.gd / bloque_sorpresa.gd / camara.gd / hud.gd
  modelo_glb.gd            Carga una parte de un .glb, la escala/orienta y limpia sus animaciones
materiales/
  oscuridad.gdshader       Velo con un círculo de luz por fuente
  fuego.gdshader           Llamas de las hogueras
  bandera.gdshader         Tela que ondea
  bloque.gdshader          Bloques del nivel con bordes por casilla
niveles/nivel_1_1.txt      Mapa del nivel (editable a mano)
assets/modelos/            .glb del grupo y sus texturas (importadas a 1024 px)
assets/blender/            bandera_original.blend (el vuestro) y bandera_juego.blend (preparado para el juego)
assets/sonidos/            Efectos generados por código
tools/
  generar_nivel.py         Genera el mapa a partir de la disposición del 1-1
  preparar_bandera.py      Prepara y exporta la bandera desde Blender
  generar_sonidos.py       Sintetiza los efectos de sonido
  prueba_jugabilidad.gd    20 pruebas automáticas de las mecánicas
  bot.gd                   Bot que juega el nivel completo
```

### Editar el nivel

`niveles/nivel_1_1.txt` es un mapa de 15 filas: un carácter = una casilla de 1×1 m.

```
#  suelo            B  bloque tierra      ?  bloque sorpresa     S  madera (escalera)
T  tronco           Z  zorro              M  mapache             P  inicio
C  hoguera (punto de control)             F  bandera (meta)
l  luciérnaga       m  mariposa           a  arbusto             A  árbol (detrás del camino)
```

### Imágenes del fondo y de la bandera

- **Bandera de la UA**: `assets/modelos/bandera_ua.png` (logo de la UA centrado sobre fondo blanco, en la
  proporción cuadrada de la tela). El juego la carga sola; sin ella, la tela sale blanca.
- **Fondo**: `assets/fondos/fondo_bosque.jpg`. Se pone en `textura_fondo` del nodo `Nivel` de `main.tscn`.
  `nivel.gd` coloca varias copias seguidas, alternando la imagen normal y en espejo para que no se note la
  unión, y las desplaza con paralaje (`paralaje_fondo`). `color_fondo` la oscurece y `altura_fondo` la escala.

### Pruebas

```
godot --headless -s tools/prueba_jugabilidad.gd           # 20 pruebas: salto, monedas, pisotón, luz, checkpoints, vidas, bandera...
godot --headless --fixed-fps 60 -s tools/bot.gd           # el bot completa el nivel (≈40 s, gana)
```

## Requisitos del enunciado

| Requisito | Dónde |
|---|---|
| Escena principal | `escenas/main.tscn` |
| Control por teclado | `jugador.gd` + Input Map en `project.godot` |
| Eventos / comportamientos programados | bus `Eventos`, `Area3D` de enemigos, hogueras, recargas y bandera; IA de patrulla; activación de enemigos al entrar en pantalla; aparición de enemigos según la luz |
| Mecanismos temporales | reloj de 300 s, consumo de luz por segundo, aguante de 4 s sin luz, aura de 8 s, invulnerabilidad de 2 s tras reaparecer, coyote time, buffer de salto, tweens y fundidos |
| Colisiones | `CharacterBody3D` + mundo, `Area3D` para pisotón/daño, recargas, checkpoints y meta, `RayCast3D` de bordes, golpes de cabeza a bloques |
| Condición de derrota | perder las 3 vidas (enemigo, vacío u oscuridad) o agotar el tiempo |
| Puntuación | zorro 100, mapache 200, moneda 200, luciérnaga 50, mariposa 500, 50 por segundo sobrante, récord guardado |
| Interfaz | `hud.tscn`: puntos, monedas, barra de luz, mundo, vidas, tiempo, avisos, paneles y textos flotantes |
| Reiniciar | tecla R o botón en los paneles (con fundido) |

## Cómo encaja con la rúbrica (para la memoria)

**Integración de Blender.** Se usan todos los modelos y sus animaciones (incluida la mariposa). La bandera se
preparó con un script de Blender (`tools/preparar_bandera.py`), y sus problemas están resueltos y documentados
en "Dificultades".

**Interacción y animaciones.** La velocidad de las animaciones se calcula a partir de la velocidad real
(metros por ciclo medidos en cada `.glb`), así que los pies no patinan. Las poses de salto y de muerte son
procedurales (`SkeletonModifier3D`) y se mezclan con `influence`. Hay transiciones con mezcla
reposo ↔ correr, *squash* al aterrizar, inclinación en el aire y aplastamiento con polvo en los enemigos.

**Mecánicas y lógica.** Los estados de la partida y del jugador son explícitos. El nivel tiene vidas y puntos
de control. 20 pruebas automáticas y un bot que completa el nivel lo verifican.

**Interfaz.** Barra de luz que cambia de color y parpadea al agotarse, avisos contextuales, paneles con el
motivo de la derrota y fundidos entre estados.

**Calidad de la experiencia.** Fundidos al empezar, morir, reaparecer y reiniciar. Sonidos para cada evento,
ambiente de grillos y crepitar 3D de las hogueras.

**Creatividad.** La oscuridad convierte el 1-1 en otro juego: hay que gestionar la luz, se avanza de hoguera en
hoguera y los enemigos se intuyen por los ojos antes de verlos.

**Punto extra.** Todo el sistema de luz y oscuridad:
- registro de fuentes de luz;
- shader de pantalla con varias luces;
- visibilidad dinámica de los enemigos;
- energía con recargas;
- checkpoints con reaparición y vidas.

Además: poses procedurales sobre el rig, sincronización de animación y velocidad, shaders de fuego y de
bandera, sonido sintetizado y pruebas automáticas.

## Dificultades encontradas y cómo se resolvieron

1. **Cada .glb traía una escena entera** (suelo, varios objetos, fondo…). `ModeloGLB` instancia el .glb,
   conserva solo los nodos pedidos, lo recoloca (pies en el origen, mirando a +X, altura en metros) y lo cachea.
2. **Root motion**: la animación del zorro desplaza su hueso `Root` 20 m y la del mapache mueve el nodo
   `Control_mapache`. Se anula al cargar para que el código controle el movimiento.
3. **Pies que patinan**: se midió en cada .glb cuánto avanza un ciclo de animación (personaje 0,94 m, zorro
   3,15 m, mapache ~8,8 m por clip) y la velocidad de reproducción se calcula a partir de la velocidad real.
4. **No hay animación de salto ni de muerte**: se crearon como poses procedurales con `SkeletonModifier3D`,
   que gira huesos del rig por encima de la animación y se mezcla con `influence`.
5. **La mariposa vuela por una trayectoria** en su animación: se quitan sus pistas de posición/rotación pero se
   conserva el *shape key* del aleteo, y el vuelo en ocho se hace por código.
6. **Materiales que no se exportan bien**: el fuego (`fire_1/2`) y la mariposa tenían albedo negro y emisión
   blanca y se veían como manchas blancas; las hojas del árbol usaban un degradado procedural de Blender.
   Se sustituyen por nombre en Godot (shader de fuego, material luminoso, `GradientTexture2D`).
7. **La bandera** era un único objeto sin materiales, con la tela como un quad en diagonal y la textura fuera
   del archivo. El script de Blender separa la tela, la orienta para la vista lateral, la subdivide para que
   pueda ondear, crea materiales y la acción `Subir`, y exporta el .glb.
8. **El arbusto tiene más de 1000 hojas** como objetos separados: se fusionan en una malla con `SurfaceTool`.
9. **Texturas de 4K**: se importan a 1024 px (de 113 MB a 16 MB en memoria de vídeo) sin tocar los .glb.
10. **Pisotón fiable**: el jugador no choca físicamente con los enemigos; un `Area3D` decide según la velocidad
    vertical y la altura si es pisotón o daño.
11. **Errores detectados con las pruebas**: al reaparecer, el límite izquierdo de la cámara (calculado antes de
    morir) empujaba al personaje hacia delante; en la animación de muerte la velocidad llegaba a 0 exacto y el
    salto se repetía sin fin. Ambos corregidos.
12. **Árboles sin copa (modificadores sin aplicar)**: en Blender la copa del árbol se construye con
    modificadores: un *Array* (Matriz) que repite la hoja 22 veces, *Subdivision Surface* para suavizarla y
    *Solidify* (Solidificar) para darle grosor. El exportador glTF no conserva los modificadores como tales;
    en el primer `.glb` cada hoja llegó a Godot como un plano suelto, así que el árbol se veía casi sin copa
    y con hojas de papel. La solución fue volver a exportar el árbol por separado, con la opción de aplicar
    los modificadores activada, para que la geometría final (las 22 hojas con su volumen) quede guardada en
    la malla: `assets/modelos/arbol.glb`, con el tronco y los ocho grupos de hojas como nodos propios. En el
    juego se carga con `ModeloGLB`, indicando la base del tronco y la altura total del modelo para escalarlo,
    y se sigue sustituyendo el material `degradado_hoja` porque el degradado procedural tampoco se exporta.
13. **Objeto sobrante en la hoguera**: la esfera `bola_fire`, que en Blender solo era el modelo de las
    partículas, se exportó como un objeto más. `ModeloGLB` tiene ahora la opción `quitar_nodos` para eliminarla.
14. **Fondo que no cubría todo el nivel (fondo en espejo)**: una sola imagen de fondo no alcanza para los
    212 m del nivel, y al repetirla sin más se nota un corte en cada unión, porque el borde derecho de la
    imagen no encaja con el izquierdo. Se colocan varias copias una al lado de otra alternando la imagen
    normal y su reflejo horizontal (`uv1_scale.x = -1`): así cada borde se une con su propio reflejo y la
    costura desaparece. El número de copias se calcula a partir del ancho del nivel y del paralaje, y el fondo
    se desplaza al 60 % de la velocidad de la cámara para dar sensación de profundidad.
15. **Árboles flotando (franja de suelo de fondo)**: los árboles se colocan detrás del camino, a una distancia
    que depende de su altura para que la copa no tape al personaje ni a los enemigos. Pero el suelo del nivel
    solo tiene un metro de fondo, así que más atrás no había nada y los árboles flotaban sobre la imagen del
    bosque. Se añadió una franja de tierra con césped de 9 m de profundidad detrás del camino, solo
    decorativa (sin colisiones) y dibujada con `MultiMesh` como el resto de bloques. No se pone en los
    huecos del nivel, y tampoco se colocan árboles allí, para que los huecos se sigan leyendo como caídas.

## Recursos y herramientas a declarar

- Modelos y texturas del grupo. Indicad el origen de las texturas de madera, corteza y césped que venían en
  los .blend.
- Imagen de fondo (`fondo_bosque.jpg`): generada con una herramienta de IA. Indicad cuál.
- Logo de la Universidad de Alicante usado en la bandera: indicad de dónde se ha obtenido.
- `bandera.blend` contenía rutas del complemento *Hyper3D Rodin* (generación de modelos con IA): si el modelo de
  la bandera se generó con él, declaradlo.
- Sonidos: generados por código (`tools/generar_sonidos.py`), sin material de terceros.
- Uso de herramientas de IA en el desarrollo, si procede.
