# gadgets-games-murmel

Murmel for the gadgets of [polpo](https://github.com/polpo-system/polpo): peg solitaire on the
English board of 33 holes, with a solver. Frank Hrebabetzky came to know the game in Brazil, where
it is called "Resta Um" (one remains), and named it after the German word for the small glass
spheres it is played with.

```
portia.Install gadgets-games-murmel
```

## Playing

    Desktops.OpenDoc Murmel.Panel     the board
    Desktops.OpenDoc Murmel.Text      the author's notes on the game and the solver

A marble jumps over a horizontal or vertical neighbour into the empty hole behind it, and the
neighbour is taken away; the aim is one marble. In the play mode a left click selects a marble and
a second one the hole it jumps into. In the set mode each click puts a marble into a hole or takes
it out, and Fill and Clear fill or empty the board.

Automatic Play lets the solver look for the way to the fewest marbles from the board as it is. It
builds the positions after one move, then after two, and so on, and drops the ones equal to
another or to its mirror image; the small square at the corner of the board turns it over to show
the progress. A nearly full board is beyond it: the author measured 16 marbles at ten minutes and
20 at more than 20 hours. Replay shows the solution it found. With Sound the solver ticks for each
position. `tools/Murmel.Tool` has the commands to click.

## What is here

    src/Murmel.Mod                        the board and its moves
    src/Game1.Mod                         the search
    src/MurmelGad.Mod                     the board gadget and the commands of the panel
    src/BTasks.Mod, SoundLS.Mod           the author's background tasks and tones
    share/Murmel.Panel, Murmel.Text       the panel and the notes
    tools/Murmel.Tool
    test/MurmelTest.Mod

Murmel is by Frank Hrebabetzky (2000), in Contrib/hreba of ETH Oberon (`Murmel000717.Arc`, the same
as `Murmel.Arc` there). The first commit has the files as they came out of the archive, the second
the sources as plain text. The author's Lib.BTasks.Mod and Lib.SoundLS.Mod are named after their
modules, as portia wants. It compiles with all eight of polpo's compilers and needs the packages
gadgets, gadgets-rembrandt and sound.

## Changes for polpo

- SoundLS played its tones on the loudspeaker of the PC through the ports of its timer, which a
  Linux process cannot reach: a square wave of the same frequency goes to the sound device through
  Sound0 of the package sound.
- The compilers other than the x86 one want a type declared before a record uses it, overriding
  methods exported as the ones they override, procedures declared before their first use and FOR
  counting with variables: Game1 and Murmel are written so.
- A row of the board is a CHAR whose bits are its cells. They were read and written through
  `SYSTEM.VAL(SET, row)`, four bytes from the row on, which put cells into other rows on
  big-endian machines; arithmetic on the byte does it now.
- The desktop sends track messages as long as a button is held, and the board acted on each: a
  click in the set mode toggled a cell several times, and in the play mode it could undo the
  selection. The board waits for the release now.

## Tests

    MurmelTest.Run    16 checks: the full board, each cell set and cleared alone, right and wrong
                      jumps, the first moves, mirror images, the solver on four and on ten marbles
                      (to one) and on three that cannot move; it needs the desktop's display

## License

Frank Hrebabetzky published Murmel in the Contrib section of ETH Oberon without terms of its own.
The files written for polpo (`tools/`, `test/`, this README) are under the GNU General Public
License, version 3 (`LICENSE`).
