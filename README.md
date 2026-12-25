# SimpleHunter

Simple addon for Hunters on **WoW Forever** (Interface `16001`).

## English

Shows your ammo count on the ammo icon. When you have a target, a panel opens to its right with the target's name, a range state, its approximate distance in yards and a bar that lights up the current zone (melee, dead zone, ranged, out of range).

| State | Color | Meaning |
|---|---|---|
| `ON RANGED` | Green | You can shoot, but not melee |
| `MELEE` | Light blue | You can melee, but not shoot |
| `DEADZONE` | Red | Too far to melee, too close to shoot |
| `OUT OF RANGE` | Gray | Beyond shooting range |

- States only show on targets you can attack.
- The distance is exact (`12.3 yd`) when the game gives the target's position, which is documented only for group members outdoors. Otherwise it is a bracket such as `10-15 yd`.
- The count and the icon border turn red when ammo is below 400 (adjustable in the menu).
- Move the frame with **Shift + left click** on the icon. The target panel does not block clicks, and it stays hidden when there is no state or distance to show, such as with a friendly NPC.

**Install:** copy the `SimpleHunter` folder into `Interface/AddOns/`, then restart the game or run `/reload`.

**Options:** type `/SH` to open the menu. It sets the size of the whole interface (50% to 200%), the ammo count that triggers the low ammo alert (0 turns it off) and whether the addon is shown. Without a target, a sample one is displayed while the menu is open. Settings are saved. The menu also shows the version, the author and the list of commands.

**Commands:** `/SH` opens or closes the menu | `/SH on` | `/SH off` | `/SH reset` moves the frame back to its default position

## Español

Muestra tu munición sobre el ícono. Cuando tenés un target, se abre un panel a la derecha con su nombre, el estado de rango, la distancia aproximada en yardas y una barra que ilumina la zona actual (melee, deadzone, a distancia, fuera de rango).

| Estado | Color | Significado |
|---|---|---|
| `ON RANGED` | Verde | Podés disparar, pero no pegar en melee |
| `MELEE` | Celeste | Podés pegar en melee, pero no disparar |
| `DEADZONE` | Rojo | Muy lejos para melee, muy cerca para disparar |
| `OUT OF RANGE` | Gris | Fuera del rango de disparo |

- Los estados solo aparecen con objetivos que podés atacar.
- La distancia es exacta (`12.3 yd`) cuando el juego da la posición del target, algo documentado solo para miembros de tu grupo y al aire libre. Si no, es un rango, por ejemplo `10-15 yd`.
- El contador y el borde del ícono se ponen rojos cuando la munición baja de 400 (se ajusta en el menú).
- Mové el frame con **Shift + clic izquierdo** sobre el ícono. El panel del target no bloquea los clics, y queda oculto si no hay estado ni distancia para mostrar, por ejemplo con un NPC amistoso.

**Instalación:** copiá la carpeta `SimpleHunter` en `Interface/AddOns/`, y reiniciá el juego o usá `/reload`.

**Opciones:** escribí `/SH` para abrir el menú. Ajusta el tamaño de toda la interfaz (50% a 200%), la cantidad de munición que activa el aviso de munición baja (0 lo apaga) y si el addon se muestra. Si no tenés un target, aparece uno de ejemplo mientras el menú está abierto. Los ajustes se guardan. El menú también muestra la versión, el autor y la lista de comandos.

**Comandos:** `/SH` abre o cierra el menú | `/SH on` | `/SH off` | `/SH reset` devuelve el frame a su posición inicial


## Gallery
<img width="322" height="74" alt="Captura de pantalla 2026-12-25 130419" src="https://github.com/user-attachments/assets/9fec9d0d-dd9a-4d71-89ad-6d23f6a912b7" />
<img width="307" height="85" alt="Captura de pantalla 2026-12-25 130403" src="https://github.com/user-attachments/assets/05752163-e4c9-441b-a9ab-10dc3bee65eb" />
<img width="313" height="99" alt="Captura de pantalla 2026-12-25 130439" src="https://github.com/user-attachments/assets/b5f7d54f-dc25-4aa9-b6b2-20ef9ba0d5e3" />
<img width="303" height="64" alt="Captura de pantalla 2026-12-25 130452" src="https://github.com/user-attachments/assets/2971c068-f9ad-4b46-b947-9d80b3da821c" />
<img width="724" height="347" alt="Captura de pantalla 2026-12-25 130541" src="https://github.com/user-attachments/assets/72fe48cc-9541-42b6-bb5b-20d181f3ccff" />
