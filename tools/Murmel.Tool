Murmel - peg solitaire with a solver (Frank Hrebabetzky)

  Desktops.OpenDoc Murmel.Panel        the board
  Desktops.OpenDoc Murmel.Text         the author's notes: the game, the solver, its times

A marble jumps over a horizontal or vertical neighbour into the empty hole behind it, and the
neighbour is taken away. Leave one marble.

Mode Play: click a marble with the left button, then the hole it jumps into; wrong moves are
refused. Mode Set: each click puts a marble into a hole or takes it out, Fill fills the board,
Clear empties it.

Automatic Play lets the solver look for the way to the fewest marbles from the board as it is;
the small square at the corner of the board turns it over to show the progress, a row of dots
for each move. It needs a board that is not too full: 16 marbles took ten minutes on the
author's 450 MHz machine. Replay shows the solution move by move, or one move a click with
single step. Sound ticks for each position the solver tries (package sound).
