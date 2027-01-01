# Halos & Horns

<img src="icon.png" width="128" alt="Halos & Horns icon: a trident threaded through a halo">

A free, non-commercial prop-hunt game: demons possess everyday objects to hide, angels exorcise them.
Passion project, inspired by Witch It. Made in Godot 4.7.

The latest version is always on the [Releases page](https://github.com/theobigdog/halos_and_horns/releases).

## What's in it

- **Online play** for friends: one player opens a room, everyone else joins with its code. Windows and Linux play
  together.
- **Mobification:** caught demons are exorcised and join the angels (about one angel per three players).
- **Skills:** pick two per side. Angels get Flying Dash, Alarm Cherub, Vacuum Orb, Leap of Faith, Holy Scripture,
  Holy Kick, Holy Word, Hatred Neutralizer, Righteous Chains and Wing and a Prayer. Demons get Possess, Fly,
  Teleport, Minion, Hellfire, Liquid Fire, Blinding Powder, Hound Out of Hell, Skin Swap and Fear.
- **Props that do things:** as a disguised demon, **E** lights a candle, opens a chest, takes a bite of food,
  launches a firework rocket or lights a fuse. It's risky, because it can give you away.
- **Creative:** build your own maps from hundreds of props, structures, walk-in buildings, ground blocks, trees,
  effects, portals and land templates you can sculpt. You can build alone or with visitors online, and share
  maps through a synced folder.
- **Wardrobe:** dress your angel and your demon piece by piece: halos, horns, wings, skins and trails.
- **Original music and sounds,** composed and synthesized in the game's own code.
- **Practice** for one player, and **House rules** for tuning almost every number.

## Playing

**Windows:** download `HalosAndHorns.exe` from the Releases page and run it. Nothing to install. If Windows says
"Windows protected your PC", click **More info**, then **Run anyway**.

**Linux:** download `HalosAndHorns.x86_64`, then make it runnable:

```
chmod +x HalosAndHorns.x86_64
./HalosAndHorns.x86_64
```

**Updating:** when a newer version is out, the top left corner of the main menu says **Update ready**, in gold. Click it,
and update from there: the game downloads the new version, checks its signature, replaces itself and restarts.
It only installs a build signed with the project's update key for that exact version and file.

## Hosting and joining

Everything starts at **Play a Game**.

- **Host:** **Create a Game**, then **Custom Server**. Pick the maps, the house rules and, if you like, a password, then
  **Open the gates**. The lobby shows a room code, already copied for pasting into Discord. **Start the round** when
  everybody is in, or let it start by itself.
- **Join:** **Join a Game**, type the room code (and the password, if the room has one). Everyone needs the same version
  as the host.
- **Alone:** **Create a Game**, then **Practice Alone**, as an angel or as a demon.
- **Without the relay:** under **Connection**, on the Custom Server page, the host switches the relay off and shares an
  address, which goes where the room code would. On the same Wi-Fi this just works. Over the internet it needs UDP port
  7777 forwarded to the host's PC.

Room codes go through [game-relay](https://github.com/drewburr-labs/game-relay), a relay Drew runs. It passes
packets between players without reading them, so nobody forwards ports and nobody sees anyone else's IP address.
`relay/` is a pinned copy of its scripts: update it with `tools/update_relay.sh <tag>`, never by hand.
When the relay server restarts, a game in progress pauses for a moment and carries on in the same room. If it crashes
instead, or some of the game is lost on the way, the game ends and says why, as before.

## Controls

| Key | Angel | Demon |
| --- | --- | --- |
| WASD / Space | Move / jump | Move / jump |
| Shift | Run | Run |
| Ctrl | Sneak | Sneak |
| 1 | Taunt (a random one) | Taunt (a random one) |
| E | Open or shut a door | Open or shut a door; animate your disguise, if it can |
| X | Work a switch | Work a switch |
| Alt | Look around without turning (hold) | Make your Minion jump |
| Left click | Throw a blessing | Turn into the outlined prop (hold: back to demon form) |
| Q / Right click | Skill 1 / Skill 2 | Skill 1 / Skill 2 |
| F | Melee | |
| T | First/third person | First/third person |
| G | Swap skills at the shrine | Swap skills at the shrine |
| Enter / Backspace | Chat to everyone / to your team | Chat to everyone / to your team |
| Tab (hold) | Roster | Roster |
| F5 / F6 | Yes / no, when the players vote on kicking somebody | Yes / no, when the players vote on kicking somebody |
| Esc | Menu | Menu |

Every key but Esc can be changed in **Settings & Controls**, which also has the mouse speed, graphics, sound, text size and
the list of Creative's keys. **Ctrl +** / **Ctrl -** change the text size anywhere.

## Fair play

The host is the referee. It decides every hit, checks movement (speed, going up, walking through walls, leaving the map),
mirrors stamina and Hatred, checks every skill against your loadout and cooldowns, only lets a demon copy a prop that is
near it, and limits how much anyone may send. While the demons hide, no angel's game is told where they are. No angel's game
is ever told which player a disguised demon is.

Somebody the host has to refuse again and again is kicked. The second time, they can't come back to that room. The host can
switch that off, under **Players**.

Whoever the host kicks can come back after 30 seconds. A second kick is a ban, which the host can lift again. While the host is away,
four or more players can vote to kick somebody (never the host): **Players**, *Vote out*.

In a **Creative Session** with visitors, whoever joins can look around and changes nothing until the host lets them build, with one
click by their name, or everybody at once.
Saving a copy of the host's map takes a click of its own: for that person, and for that map only. A map you played on in somebody's
game stays with them too: when you leave, your own last map is back behind the menu.

**Players** (in the lobby, or Esc in a round), or typed in the chat:

| Who | What |
| --- | --- |
| Everyone | Mute (`/mute Name`), report (`/report Name why`) |
| Host | Silence (`/silence Name`), kick (`/kick Name`), ban (`/ban Name why`, `/unban Name`), lock the room (`/lock`, `/unlock`) |

A report is a text file in the game's `reports` folder: one on the reporter's computer, and one on the host's with what the
host saw. Nothing is sent anywhere else.

**What this can't do:**

- During the hunt an angel's game has to be told where the props to draw are, disguised demons included, so a hacked game can
  still pick them out. Nor can it tell a very good aim from an aimbot.
- A ban goes by a number the game makes up for itself (and by address when hosting directly). Somebody determined can get a
  new one. Steam accounts will fix that. Until then: lock the room.
- The host's own game is trusted. Don't play with a host you don't trust.

## Developers

- **Run from source:** install [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (standard,
  not .NET), import `project.godot`, and press F5.
- **Releases:** publish a GitHub release tagged like `v0.11.0`. The tag is the version.
  [The release builds workflow](.github/workflows/release-builds.yml) builds, signs and attaches the Windows and
  Linux files a few minutes later. Signing needs the `UPDATE_SIGNING_KEY` secret.
- **Tests:** they live in `tests/` and run headless, e.g. `godot --headless -s res://tests/test_models.gd`.
  The `.sh` ones (multiplayer, building together, maps, updater) need bash and `GODOT=<path to godot>`. Tests
  keep their own settings and maps, so they never touch yours.
- **Palette pictures:** after adding pieces, run `tools/make_thumbs.gd -- --missing` (it needs a window).
- **Icon:** after changing `icon.svg`, run `godot --headless -s res://tools/make_icon.gd`.

## License

Free forever, never for profit. Code: PolyForm Noncommercial 1.0.0. Art and sound: CC BY-NC-SA 4.0. See
[LICENSE.md](LICENSE.md). The original 3D models are CC0, by Kay Lousberg (KayKit): see [CREDITS.md](CREDITS.md).
