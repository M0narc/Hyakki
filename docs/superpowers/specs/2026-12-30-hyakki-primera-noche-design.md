# Hyakki: la primera noche (diseño)

Estado: **aprobado** el 2026-12-30. El nombre viene del *Hyakki Yagyō*, el desfile nocturno de los cien demonios.

> **Desde el 2027-01-01** se elige un personaje y cada uno usa solo su camino. Los cambios de reglas, cartas y números de soldados están en el [diseño de personajes](2027-01-01-personajes-design.md), que manda donde se contradigan.

## Intención

Un survivors en el Sengoku jidai: un samurái aguanta una noche entera contra hordas de obake. Toma como base Halls of Torment y suma de Blood of Rome la posibilidad de reunir un ejército. Lo que más enganchó del género fue que sea un survivors, así que eso manda cuando haya conflicto.

**Lo que lo hace propio:** al subir de nivel elegís entre tres caminos y podés especializarte o mezclar.

| Camino | Fantasía | Viene de |
|---|---|---|
| **Bushi** | Tu espada y tu cuerpo | Halls of Torment |
| **Onmyōdō** | Talismanes, fuegos de zorro, rayos | Halls of Torment |
| **Ejército** | Reclutás soldados que pelean con vos | Blood of Rome |

El ejército es un camino de mejoras, no un segundo juego: usa el mismo menú, la misma experiencia y las mismas hordas.

## Objetivos

- Una noche completa de 10 minutos, con jefe final, victoria y derrota.
- Que ganar sea posible especializándose en cualquiera de los tres caminos.
- 60 fps con 300 enemigos en pantalla, en Windows.

## Fuera de esta versión

Objetos, misiones, progreso entre partidas, varios personajes, clanes, monturas, formaciones, asedios, campaña y cooperativo. Son el "después", al final del documento.

## Lo que no puede pasar

- Que el ejército juegue solo y vos mires.
- Que haya un camino claramente inútil.
- Usar sprites, sonidos, textos o código de Blood of Rome, Halls of Torment o Total War.

## Cómo se juega

- **WASD o flechas:** moverse. **Espacio:** cambiar la orden del ejército. **1, 2, 3 o clic:** elegir mejora. **Esc:** pausa.
- El samurái ataca solo, hacia el enemigo más cercano.
- Los enemigos sueltan almas. Se recogen al acercarse y dan experiencia.
- Al subir de nivel el juego se detiene y ofrece 3 mejoras.
- El terreno no tiene límites. Los enemigos aparecen fuera de la pantalla.
- A los 10:00 dejan de aparecer enemigos y llega Shuten-dōji. Derrotarlo es ganar. Si el samurái muere, se pierde, aunque el jefe caiga en el mismo instante.

```
 Lv 7 [=========------]            06:42            Kills 318
 HP   [############---]

              o   o                  (o) obake
           o    i i   o              (i) ashigaru
         o     i @ i    o            (@) vos
            o   y y  o               (y) arquero
               o   o
                                     Order: ESCORT [Space]
```

## Números iniciales

Son puntos de partida; el último paso del plan los ajusta.

**Samurái:** vida 100, velocidad 80 px/s, radio de recolección 40. Katana: daño 10, cada 1,0 s, arco de 120°, alcance 36.

**Experiencia** para pasar del nivel `n` al siguiente: `5 + 8 × (n − 1)`.

### Mejoras

| Id | Nombre en el juego | Camino | Efecto por rango | Máx. |
|---|---|---|---|---|
| `edge` | Tamahagane Edge | Bushi | +20 % daño de katana | 5 |
| `iai` | Iaijutsu | Bushi | −10 % espera de katana | 5 |
| `hara` | Hara | Bushi | +20 vida máxima y cura 20 | 5 |
| `step` | Light Step | Bushi | +8 % velocidad | 3 |
| `ofuda` | Ofuda | Onmyōdō | +1 talismán que persigue; daño 8, cada 2,0 s | 5 |
| `kitsunebi` | Kitsunebi | Onmyōdō | +1 fuego que orbita a 40 px; daño 6, golpea cada 0,5 s | 5 |
| `raijin` | Raijin's Wrath | Onmyōdō | +1 rayo; daño 25 en radio 24, cada 3,0 s, a menos de 160 px | 5 |
| `seal` | Onmyōji's Seal | Onmyōdō | +15 % daño de poderes; requiere algún poder | 5 |
| `yari` | Yari Ashigaru | Ejército | +1 soldado | 5 |
| `yumi` | Yumi Archer | Ejército | +1 soldado | 5 |
| `samurai` | Samurai Retainer | Ejército | +1 soldado; requiere `yari` 3 | 3 |
| `sashimono` | War Banner | Ejército | +15 % vida y daño de soldados; requiere algún soldado | 5 |

**Oferta:** 3 mejoras distintas al azar, sin las que están al máximo ni las que tienen requisitos pendientes. El peso de cada una es `1 + 0,5 × min(rangos en su camino, 3)`, para que especializarse sea posible sin ser obligatorio. La primera oferta trae siempre una de cada camino. Si no queda ninguna, se cura 20 de vida y se sigue.

### Soldados

| Tipo | Vida | Daño | Espera | Alcance |
|---|---|---|---|---|
| `yari` | 40 | 8 | 0,9 s | 22 |
| `yumi` | 25 | 7 | 1,4 s | 110 |
| `samurai` | 90 | 18 | 1,0 s | 24 |

Se mueven a 95 px/s. Un soldado caído vuelve junto al samurái a los 12 s, con la vida completa.

- **Escolta** (`Escort`, inicial): se mantienen cerca y atacan lo que esté a menos de 70 px del samurái.
- **Carga** (`Charge`): persiguen enemigos hasta a 200 px del samurái.

### Enemigos

| Id | Nombre en el juego | Vida | Velocidad | Daño | Exp. | Desde |
|---|---|---|---|---|---|---|
| `chochin` | Chōchin-obake | 10 | 35 | 5 | 1 | 0:00 |
| `kappa` | Kappa | 25 | 45 | 8 | 2 | 2:00 |
| `hitodama` | Hitodama | 14 | 65 | 6 | 2 | 4:00 |
| `oni` | Oni | 160 | 30 | 18 | 15 | 5:00 |
| `shuten` | Shuten-dōji | 3000 | 38 | 25 | 0 | 10:00 |

- Cada enemigo daña por contacto cada 0,8 s, al samurái o al soldado que toque.
- Aparecen por segundo: 1,0 desde 0:00; 2,0 desde 2:00; 3,0 desde 4:00; 4,5 desde 6:00; 6,0 desde 8:00. Nunca más de 300 vivos.
- Peso de aparición: `chochin` 10, `kappa` 6, `hitodama` 5, `oni` 0,4.
- Aparecen a 380 px del samurái. Si quedan a más de 600 px, se reubican a 380, menos el jefe.
- **Golpe del jefe:** cada 5 s marca un círculo de radio 56 durante 1 s y después hace 30 de daño adentro, al samurái y a sus soldados. El primero llega a los 5 s. La marca queda donde estaba el samurái, sin importar la distancia al jefe. La barrera del Onmyōji lo frena.
- **Mientras marca, el jefe se queda quieto.** Es el momento para pegarle. Si muere durante el aviso, el golpe no cae.
- **En pantalla:** el jefe tiene su barra de vida abajo, y una flecha señala dónde está cuando queda fuera de la vista.

## Enfoques considerados

1. **Halls of Torment como base, ejército como camino (elegido).** Un solo juego que suma variedad. El costo es equilibrar tres caminos.
2. **Clon de Halls of Torment sin ejército.** Más simple, pero pierde lo que lo distingue. Sigue siendo el plan B: si el ejército no divierte, se quita su camino y el resto queda entero.
3. **Mitad y mitad:** manejar tropas con formaciones y además poderes. Son dos juegos a la vez, demasiado para empezar.

## Decisiones técnicas

- **Godot 4.8 y GDScript** (Godot lo eligió el usuario). Halls of Torment también está hecho en Godot.
- **La lógica va separada del dibujo.** La batalla se calcula sin nodos de escena y la pantalla solo la muestra. Así se puede probar sin abrir el juego y simular noches completas para equilibrar.
- **Sin física de Godot para las hordas:** una grilla espacial propia. Medido en esta PC: 300 enemigos, 1,1 ms por paso; 1000, 4,3 ms.
- **TDD en toda la lógica:** primero el test que falla, después el código. Lo visual y lo sonoro se comprueba con tests de carga, capturas y jugando.
- **Juego en inglés, listo para traducir:** todo texto visible pasa por `tr()`, con el texto en inglés como clave. Otros idiomas se agregan después, sin tocar la lógica.
- **Sin addons.** Las versiones publicadas de GUT y gdUnit4 no declaran soporte de 4.8 (solo la rama en desarrollo de gdUnit4), así que se usa un ejecutor de tests propio y chico.
- **Pantalla:** 640×360 escalada en enteros; sprites base de 16 px.

## Arte y sonido

Base: *Ninja Adventure*, de Pixel-boy y AAA. El `LICENSE.txt` y el `README.md` del pack confirman CC0, con uso comercial permitido. El zip está en `E:\proyectos\Games\Assets`, fuera del repo; a `assets/` se copia solo lo que se usa.

| En el juego | Sprite del pack | Cuadro |
|---|---|---|
| Samurái (vos) | `Actor/Character/SamuraiBlue` | 16×16 |
| `yari` | `Actor/Character/SamuraiRed` (sombrero cónico) + `Lance` | 16×16 |
| `yumi` | `Actor/Character/Hunter` + `Bow` | 16×16 |
| `samurai` | `Actor/Character/Samurai` + `Katana` | 16×16 |
| `chochin` | `Actor/Monster/LanternRed` | 16×16 |
| `kappa` | `Actor/Monster/KappaGreen` | 16×16 |
| `hitodama` | `Actor/Monster/Spirit` | 16×16 |
| `oni` | `Actor/Boss/DemonCyclop` | 50×50 |
| `shuten` | `Actor/Boss/GiantRedSamurai` (`Walk`, `ChargeRight`, `AttackRight`; hacia la izquierda se espejan) | 96×48 y 96×96 |
| Corte de katana | `FX/Attack/SlashCurved` | 32×32 |
| `ofuda` | `Items/Object/Paper` | 24×24 |
| `kitsunebi` | `FX/Particle/Fire`, teñido de azul verdoso | 8×12 |
| `raijin` | `FX/Elemental/Thunder` | 20×28 |
| Almas | `Items/Resource/GemPurple` | 16×16 |
| Piso | `Backgrounds/Tilesets/TilesetField` y `TilesetFloor`, verde oscuro | 16×16 |

- En personajes y monstruos cada columna es una dirección (abajo, arriba, izquierda, derecha) y cada fila un cuadro; las 4 primeras filas son la caminata.
- El pack no trae karakasa, el paraguas. En su lugar entra el **hitodama**, que cumple el mismo papel de enemigo rápido y frágil.
- Para más adelante hay tengu, mapache, esqueletos, cíclopes, ranas gigantes y dragones.
- El tinte nocturno no puede volver ilegibles al samurái ni a los enemigos.
- Todo archivo externo se anota en `assets/CREDITS.md` con autor, enlace y licencia.
- El `Godot Project V4.zip` del mismo autor no se usa: solo tomamos arte y sonido.

## Después, por orden sugerido

1. Objetos y progreso entre partidas (Halls of Torment).
2. Más personajes y escenarios.
3. Clanes, formaciones y monturas (Blood of Rome).
4. Campaña. El cooperativo online, solo si el juego lo justifica.
