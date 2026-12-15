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
  A              button 1 AND coin. TAP A TO PUT A CREDIT IN: most games (Dragon's Lair, Space Ace...) do not start without one.
  B  C           button 2, button 3
  D  E  F        the game's skill / extra buttons (easy, medium, hard; Singe games use them as they like)
  1              Start. Put a credit in first (tap A), then press 1.
  2              Start 2 AND coin 2, as in the earlier package: it puts a credit in. You do not need it for one player.
  I (Select)     tap = pause / resume, hold 3 seconds = leave the game
  1 + 2 together (within a tenth of a second) = the same as Select, for a cabinet with no Select key.
  Typing games that read the whole keyboard get every key, so 1, 2 and I do their own thing there: leave with Esc.
  In Dragon's Lair 1, button 1 (A) also opens the game's own menu while you are in its menus: that is the game, not this port.
  To get a credit with Start alone (one press), put   export HYPSEUS_AUTOCOIN=1   in the launcher: then 1 puts a coin in first.
  All keys are listed in hypinput.ini. The PC keyboard also has Esc = quit, P = pause, F1 service, F2 test, F3 reset, F12 screenshot.
  Mouse buttons keep working in Singe games that use a gun/mouse.

SCREEN: 640x480 (the device's screen). Hypseus scales the video with the GPU. 1280x720 uses the same code and was not checked on a screen.
SOUND : the launcher uses the stock sound card ("internal"). The volume is the knob's; hypseus-launch.log has an "audio:" and a "volume:" line.

FILES IT MAKES: hypseus-launch.log (delete to reset), hypseus-scan.log, logs/, ram/ (Singe saves), screenshots/.
LIBRARIES in libs/ (the device lacks them): SDL2_mixer 2.0.1, SDL2_ttf, libpng16, libzip, libvorbis, libvorbisfile, libogg. All other libraries are the device's.
LICENCE: GPL-3.0 (LICENSE.txt). Send hypseus-launch.log back if something does not start.
