# Hyakki: personajes y selección (diseño)

Estado: **aprobado e implementado** el 2027-01-01, con los ajustes del final. Cambia en parte el diseño de la [primera noche](2026-12-30-hyakki-primera-noche-design.md): donde se contradigan, manda este.

## Intención

Pedido del usuario: una pantalla como la de Diablo 2 para elegir entre el guerrero, el mago y el comandante, y que a cada uno le toquen solo sus cartas. Así la partida tiene identidad desde el primer segundo, en vez de depender de las cartas que salgan.

## Objetivos

- Tres personajes que se sientan distintos antes de la primera subida de nivel.
- Elegir, jugar, morir y volver a elegir sin cerrar el juego.
- Que los tres aguanten una cantidad de tiempo parecida.

## Fuera de este ticket

- **Ticket aparte: guardado.** Menú principal, 4 slots, continuar y borrar partidas.
- **Ticket aparte: selección de noche.**
- Progreso permanente y personajes por desbloquear.

## Lo que no puede pasar

- Que el Taishō mire mientras su ejército juega solo.
- Que se pueda mezclar cartas de dos personajes.

## Personajes

| | Bushi | Onmyōji | Taishō |
|---|---|---|---|
| Id | `bushi` | `onmyoji` | `taisho` |
| Camino de cartas | `bushi` | `onmyodo` | `army` |
| Vida | 100 | 70 | 90 |
| Velocidad | 80 | 85 | 80 |
| Katana | daño 10 | no tiene | daño 8 |
| Empieza con | nada más | Ofuda, rango 1 | Yari Ashigaru, rango 2 |
| Sprite del pack | `SamuraiBlue` (el actual) | `SorcererOrange` (sombrero con talismán) | `KnightGold` (casco dorado) |
| Texto en pantalla | "Lives and dies by the sword" | "Commands talismans, fire and thunder" | "Wins battles with other people's swords" |

- El rango inicial cuenta para el máximo: el Onmyōji puede tomar Ofuda 4 veces más.
- El Ofuda pasa a ser el ataque básico del Onmyōji, así que se refuerza: daño 10 cada 1,0 s (antes 8 cada 2,0 s).
- Espacio y la orden del ejército solo existen para el Taishō.

## Cartas

Con 4 cartas por personaje y 3 por oferta se verían siempre las mismas. Cada uno suma 2 y queda con 6.

| Id | Nombre en el juego | Personaje | Efecto por rango | Máx. |
|---|---|---|---|---|
| `odachi` | Ōdachi | Bushi | +12 % alcance de katana | 5 |
| `zanshin` | Zanshin | Bushi | +1 de vida cada 10 bajas | 5 |
| `kujiin` | Kuji-in | Onmyōji | los poderes se repiten 8 % antes | 5 |
| `kekkai` | Kekkai | Onmyōji | barrera que anula un golpe; vuelve a los 20 s, 3 s menos por cada rango extra | 5 |
| `taiko` | War Drum | Taishō | los soldados atacan 10 % antes | 5 |
| `jinkai` | Jinkai | Taishō | los caídos vuelven 0,8 s antes | 5 |

- `taiko` y `jinkai` piden tener algún soldado, como War Banner.
- `kujiin` acorta la espera de Ofuda y Raijin, y el tiempo entre quemaduras de Kitsunebi.
- `kekkai` se ve como un aro alrededor del Onmyōji mientras está lista.
- `odachi` también agranda el dibujo del corte.

**Oferta:** 3 cartas distintas, todas del personaje, con la misma probabilidad. Se quitan dos reglas que ya no tienen sentido: la primera oferta con una de cada camino y el peso por especialización.

## Pantalla de selección

El juego abre acá. Cuando exista el guardado, el menú principal irá antes.

```
                 Choose your warrior


        (gris)         [ a color ]        (gris)
         Bushi          Onmyōji           Taishō
                       un paso al
                         frente

          Commands talismans, fire and thunder
            Health 70    Starts with: Ofuda

            [A/D] choose     [Enter] begin
```

- Los tres están parados sobre el piso de la noche, a 4 veces su tamaño.
- El elegido da un paso al frente, camina en el lugar y se ve a color; los otros, apagados y quietos.
- **A/D o flechas:** cambiar. **Enter o Espacio:** empezar. **Mouse:** pasar por encima elige, clic empieza.
- Al abrir está elegido el último que se jugó en esa sesión; la primera vez, el Bushi.

**Para volver a elegir:** la pantalla final conserva "Try again [R]", con el mismo personaje, y suma "Change warrior [C]". La pausa también suma "Change warrior [C]", que abandona la noche.

## Enfoques considerados

1. **Una tabla de personajes (elegido).** `src/data/characters.gd` guarda los números, el camino y los rangos iniciales; la batalla recibe cuál se usa. Sumar un cuarto personaje es agregar una fila y sus cartas.
2. **Una clase por personaje.** Daría más libertad para mecánicas únicas, pero hoy `Powers` y `Army` ya funcionan solos según los rangos, así que duplicaría código.
3. **Un solo héroe y cartas mezcladas, con preferencia por un camino.** Es casi lo que hay hoy; no cumple lo pedido.

## A criterio de quien programa

Colores del apagado, distancias y animación de la selección, y el dibujo de la barrera.

## Cómo se comprueba

- TDD para la lógica: números y rangos iniciales de cada personaje, que 200 ofertas seguidas no traigan nunca una carta ajena, y el efecto de cada carta nueva.
- En el juego abierto: elegir con teclado y mouse, empezar, morir, reintentar y cambiar de personaje.
- Partidas automáticas con varias semillas por personaje, comparando cuánto aguantan. Los números se corrigen si uno queda muy atrás; el ajuste fino sigue en la tarea 9.

## Ajustes al implementarlo

- **Taishō reforzado.** Con los números aprobados aguantaba unos 280 s en las partidas automáticas, contra unos 540 de los otros dos. Ahora los tres quedan parecidos.

  | Soldado | Vida | Daño |
  |---|---|---|
  | `yari` | 60 (antes 40) | 12 (antes 8) |
  | `yumi` | 35 (antes 25) | 11 (antes 7) |
  | `samurai` | 130 (antes 90) | 26 (antes 18) |

  Además vuelven a los 7 s (antes 12), el Taishō empieza con 2 lanceros (antes 1) y su katana hace 8 (antes 6).
- **Jinkai** baja de 1,5 a 0,8 s por rango: sobre 7 s, cinco rangos de 1,5 darían una espera negativa.
- **El sprite `Noble`** parecía un detective a tamaño grande; se cambió por `SorcererOrange`.
