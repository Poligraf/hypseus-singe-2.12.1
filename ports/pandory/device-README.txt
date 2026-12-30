HYPSEUS SINGE 2.12.1 for the Pandory DX
Laserdisc games (Dragon's Lair, Space Ace, Singe games...). Upstream: https://github.com/DirtBagXon/hypseus-singe
Port: https://github.com/Poligraf/hypseus-singe-2.12.1 (branch 2.12.1-pandorydx). Built with Linaro GCC 6.3.1 against the device's SDL 2.0.7.

WHAT YOU MUST ADD YOURSELF (no games are included)
  Singe games    : pandory/hypseus/singe/<name>/   with <name>.singe, <name>.txt (framefile) and the video files
  Classic games  : pandory/hypseus/vldp/<name>/    with <name>.txt and the .m2v video, and the ROM set in pandory/hypseus/roms/<name>.zip
  <name> is the folder name (for classic games it is the Hypseus game id, for example aceeuro).

HOW TO START A GAME FROM THE MENU (the menu cannot pass arguments)
  The launcher takes the game from ITS OWN FILE NAME: roms_pandory/scripts/asterix.sh starts the game in singe/Asterix (case does not matter).
  1. Copy your game folders in.
  2. Start "hypseus_scan" once from the menu. It writes one launcher per game into roms_pandory/scripts (lower case, spaces become _).
     The result is listed in pandory/hypseus/hypseus-scan.log.
  3. Restart the menu (or reboot): the games are listed. Singe and classic games work the same way.
  To add one by hand: copy pandory/hypseus/hypseus.sh.template to roms_pandory/scripts/<folder name>.sh.
  A launcher you wrote yourself is never overwritten by the scan.

CONTROLS (player 1 only: no Hypseus game has two players)
  Arrows         move
  A B C D E F    the six buttons (button 1, 2, 3, then skill easy / medium / hard; Singe games use them as they like)
                 A is also a coin, as in the earlier package (button 1 and coin together).
  1              Start. It puts a credit in by itself: ONE PRESS and the game starts (Dragon's Lair needs a credit).
  2              Start 2, with coin 2 first, as in the earlier package. You do not need it for one player.
  I (Select)     tap = pause / resume, hold 3 seconds = leave the game
  1 + 2 together (within a tenth of a second) = the same as Select, for a cabinet with no Select key.
  Typing games (typing-md2) need a USB keyboard: they read typed letters and Enter. They get every key, so 1, 2 and I do
  their own thing there; F1 pauses, Esc leaves.
  In Dragon's Lair 1 button 1 (A) also works the game's own menus: that is the game, not this port.
  If a game gives a credit twice, put   export HYPSEUS_AUTOCOIN=0   in its launcher: then 1 is only Start and A is the coin.
  All keys are in hypinput.ini. The PC keyboard also has Esc = quit, P = pause, F1 service, F2 test, F3 reset, F12 screenshot.
  Mouse buttons keep working in Singe games that use a gun/mouse.

SCREEN: 640x480 (the device's screen). Hypseus scales the video with the GPU. 1280x720 uses the same code and was not checked on a screen.
SOUND : the launcher uses the stock sound card ("internal"). The volume is the knob's; hypseus-launch.log has an "audio:" and a "volume:" line.

FILES IT MAKES: hypseus-launch.log (delete to reset), hypseus-scan.log, logs/, ram/ (Singe saves), screenshots/.
LIBRARIES in libs/ (the device lacks them): SDL2_mixer 2.0.1, SDL2_ttf, libpng16, libzip, libvorbis, libvorbisfile, libogg, and SDL2_image, which only the Pandora Box DX 1.1 lacks. All other libraries are the device's.
LICENCE: GPL-3.0 (LICENSE.txt). Send hypseus-launch.log back if something does not start.
