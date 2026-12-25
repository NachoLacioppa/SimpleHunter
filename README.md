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
- The top right corner tells whether you can see the target to attack it: `IN SIGHT`, `NO SIGHT` (something is in the way) or `NOT FACING` (turn around). The game has no direct check for this, so it is worked out from the target's nameplate (turn enemy nameplates on, `V` by default) and from the error of a failed attack, shown for 3 seconds. `NOT FACING` only appears after a failed attack. Nothing is shown when it is unknown.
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
- La esquina superior derecha indica si ves al target para atacarlo: `IN SIGHT` (a la vista), `NO SIGHT` (algo lo tapa) o `NOT FACING` (no estás mirando hacia él). El juego no tiene una consulta directa para esto, así que se deduce de la placa de nombre del target (activá las de enemigos, por defecto con `V`) y del error de un ataque fallido, que se muestra 3 segundos. `NOT FACING` solo aparece después de un ataque fallido. Si no se sabe, no se muestra nada.
- El contador y el borde del ícono se ponen rojos cuando la munición baja de 400 (se ajusta en el menú).
- Mové el frame con **Shift + clic izquierdo** sobre el ícono. El panel del target no bloquea los clics, y queda oculto si no hay estado ni distancia para mostrar, por ejemplo con un NPC amistoso.

**Instalación:** copiá la carpeta `SimpleHunter` en `Interface/AddOns/`, y reiniciá el juego o usá `/reload`.

**Opciones:** escribí `/SH` para abrir el menú. Ajusta el tamaño de toda la interfaz (50% a 200%), la cantidad de munición que activa el aviso de munición baja (0 lo apaga) y si el addon se muestra. Si no tenés un target, aparece uno de ejemplo mientras el menú está abierto. Los ajustes se guardan. El menú también muestra la versión, el autor y la lista de comandos.

**Comandos:** `/SH` abre o cierra el menú | `/SH on` | `/SH off` | `/SH reset` devuelve el frame a su posición inicial


## Gallery
<img width="151" height="90" alt="sh1" src="https://github.com/user-attachments/assets/6ea25c50-33c4-4843-9ef0-6d7a71354daa" />
<img width="154" height="87" alt="sh2" src="https://github.com/user-attachments/assets/06e3037b-70fd-426b-8e99-5f95056d5941" />
<img width="156" height="84" alt="sh3" src="https://github.com/user-attachments/assets/63f02fa2-1b99-46b1-adf3-6343f38c7adb" />
<img width="601" height="442" alt="sh4" src="https://github.com/user-attachments/assets/1cb844a8-7c48-4ae6-b2fc-f95539796ade" />
