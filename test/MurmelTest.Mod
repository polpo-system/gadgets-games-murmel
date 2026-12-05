MODULE MurmelTest;  (** loksh MurmelTest.Run: the board, the moves and the solver of Murmel; needs DISPLAY (BTasks
  imports the desktop) *)

IMPORT Out, Game1, Murmel;

VAR checks, fails: LONGINT;

PROCEDURE Check(what: ARRAY OF CHAR; ok: BOOLEAN);
BEGIN
  INC(checks);
  IF ~ok THEN INC(fails); Out.String("FAIL "); Out.String(what); Out.Ln END
END Check;

PROCEDURE NoDisplay;
END NoDisplay;

PROCEDURE Valid(x, y: INTEGER): BOOLEAN;
BEGIN
  RETURN (x >= 0) & (x <= 6) & (y >= 0) & (y <= 6) & ((x >= 2) & (x <= 4) OR (y >= 2) & (y <= 4))
END Valid;

PROCEDURE Count(s: Murmel.State): LONGINT;
VAR x, y: INTEGER; n: LONGINT;
BEGIN
  n := 0;
  FOR y := 0 TO 6 DO FOR x := 0 TO 6 DO IF Murmel.Occupied(s, x, y) THEN INC(n) END END END;
  RETURN n
END Count;

(* a position of n marbles that can be solved: from one marble in the middle, n - 1 jumps backwards, each
  the first one found; a jump backwards empties c and fills b and a, the cells before it *)
PROCEDURE Solvable(s: Murmel.State; n: INTEGER);
VAR x, y, d, dx, dy: INTEGER; done: BOOLEAN;
BEGIN
  Murmel.SetState(s, FALSE); Murmel.Set(s, 3, 3);
  WHILE n > 1 DO
    done := FALSE; y := 0;
    WHILE ~done & (y <= 6) DO
      x := 0;
      WHILE ~done & (x <= 6) DO
        IF Murmel.Occupied(s, x, y) THEN
          d := 0;
          WHILE ~done & (d < 4) DO
            dx := 0; dy := 0;
            CASE d OF 0: dx := 1 | 1: dx := -1 | 2: dy := 1 | 3: dy := -1 END;
            IF Valid(x - 2*dx, y - 2*dy) & ~Murmel.Occupied(s, x - dx, y - dy) & ~Murmel.Occupied(s, x - 2*dx, y - 2*dy) THEN
              Murmel.Delete(s, x, y); Murmel.Set(s, x - dx, y - dy); Murmel.Set(s, x - 2*dx, y - 2*dy); done := TRUE
            END;
            INC(d)
          END
        END;
        INC(x)
      END;
      INC(y)
    END;
    DEC(n)
  END
END Solvable;

(* the solver on s to the end, its steps called here: the desktop loop calls them in the program *)
PROCEDURE Solve(s: Murmel.State; VAR bt: Game1.BTask);
BEGIN
  NEW(bt); Game1.SearchBest(s, -1, Game1.SAMENOOFMOVES, bt);
  WHILE bt.active DO bt.handle(bt) END
END Solve;

PROCEDURE Moves(bt: Game1.BTask): LONGINT;
VAR l: Game1.ListEl; n: LONGINT;
BEGIN
  n := 0; l := bt.result.first;
  WHILE l # NIL DO INC(n); l := l.next END;
  RETURN n
END Moves;

PROCEDURE Run*;
VAR s, t: Murmel.State; g: Game1.State; m: Murmel.Move; list: Game1.List; l: Game1.ListEl; bt: Game1.BTask; x, y: INTEGER; ok: BOOLEAN;
  n: LONGINT;
BEGIN
  checks := 0; fails := 0; Murmel.DisplayMove := NoDisplay;
  NEW(s); Murmel.SetState(s, TRUE);
  Check("the full board: 32 marbles", (Count(s) = 32) & (s.Value() = -32));
  Check("the middle empty", ~Murmel.Occupied(s, 3, 3));
  ok := TRUE;
  FOR y := 0 TO 6 DO FOR x := 0 TO 6 DO
    IF Murmel.Occupied(s, x, y) # (Valid(x, y) & ((x # 3) OR (y # 3))) THEN ok := FALSE END
  END END;
  Check("the marbles on the cross, none in its corners", ok);
  Murmel.SetState(s, FALSE); ok := Count(s) = 0;
  FOR y := 0 TO 6 DO FOR x := 0 TO 6 DO
    IF Valid(x, y) THEN
      Murmel.Set(s, x, y); IF ~Murmel.Occupied(s, x, y) OR (Count(s) # 1) THEN ok := FALSE END;
      Murmel.Delete(s, x, y); IF Murmel.Occupied(s, x, y) OR (Count(s) # 0) THEN ok := FALSE END
    END
  END END;
  Check("each cell alone set and cleared, the others untouched", ok);
  Murmel.SetState(s, TRUE); NEW(m); m.x := 5; m.y := 3; m.dir := Murmel.LEFT;
  Check("a jump into the middle is right", s.MoveIsCorrect(m));
  m.x := 2; m.dir := Murmel.RIGHT;
  Check("a jump over the empty middle is wrong", ~s.MoveIsCorrect(m));
  m.x := 5; m.dir := Murmel.UP;
  Check("a jump off the board is wrong", ~s.MoveIsCorrect(m));
  m.dir := Murmel.LEFT; s.ExecuteMove(m);
  Check("after the jump", Murmel.Occupied(s, 3, 3) & ~Murmel.Occupied(s, 4, 3) & ~Murmel.Occupied(s, 5, 3) & (Count(s) = 31));
  Murmel.SetState(s, TRUE); s.BuildOptions(list); n := 0; l := list.first;
  WHILE l # NIL DO INC(n); l := l.next END;
  Check("four first moves", n = 4);
  g := s.MakeCopy(); t := g(Murmel.State); Check("a copy", (Count(t) = 32) & s.Equivalent(t));
  Murmel.Delete(t, 3, 0); Murmel.SetState(s, TRUE); Murmel.Delete(s, 3, 6);
  Check("mirror images are equivalent", s.Equivalent(t));
  Murmel.Delete(s, 2, 2); Check("different positions are not", ~s.Equivalent(t));
  Murmel.SetState(s, FALSE); Murmel.Set(s, 1, 3); Murmel.Set(s, 2, 3); Murmel.Set(s, 4, 3); Murmel.Set(s, 6, 3);
  Solve(s, bt);
  Check("four marbles in a row: three jumps to one", (Moves(bt) = 3) & (bt.finState.Value() = -1));
  Solvable(s, 10); Check("a position of ten marbles", Count(s) = 10);
  Solve(s, bt);
  Check("solved to one marble in nine jumps", (Moves(bt) = 9) & (bt.finState.Value() = -1));
  Murmel.SetState(s, FALSE); Murmel.Set(s, 0, 3); Murmel.Set(s, 3, 3); Murmel.Set(s, 6, 3);
  Solve(s, bt);
  Check("three marbles apart: no jump", (Moves(bt) = 0) & (bt.finState.Value() = -3));
  Out.String("MurmelTest: "); Out.Int(checks, 0); Out.String(" checks, "); Out.Int(fails, 0); Out.String(" failed"); Out.Ln
END Run;

END MurmelTest.
