(************************************************************************

Name	: Murmel
Purpose	: Game
Version	: 1.0
Predecessor	: 0.0
Changes:	: -
Author	: Frank Hrebabetzky
Computer	: PC >=386
Compiler	: Oberon-2
Operating Syst.	: Native Oberon V2.2
Date	: April 2000

************************************************************************)

MODULE Murmel;

IMPORT
	Game1, Out;

CONST
	SIZE* =	7;
	(* directions *)
	RIGHT* =	0;
	LEFT* =	1;
	UP* =	2;
	DOWN* =	3;
	
TYPE
	State* =	POINTER TO StateDesc;
	StateDesc* =	RECORD (Game1.StateDesc)
			state*:	ARRAY SIZE OF CHAR;
		END;
	
	Move* =	POINTER TO MoveDesc;
	MoveDesc* =	RECORD (Game1.MoveDesc)
			x*, y*, dir*:	SHORTINT;
		END;
	
	StateE* =	ARRAY SIZE, SIZE OF BOOLEAN;	(* expanded *)

VAR
	sh, sb1, sb2:	State;
	DisplayMove*:	PROCEDURE;
	I*, V*, H*, HV*, B1*, B1V*, B2*, B2V*:	LONGINT;

	
	
(* Utilities *)

(* polpo: the bits of a row through arithmetic: SYSTEM.VAL(SET, row) read and wrote the four bytes
   from the row on, which put the bit into another row on big-endian machines *)
PROCEDURE Bit (c:CHAR; x:LONGINT): BOOLEAN;
BEGIN	RETURN ODD(ASH(ORD(c), -x))
END Bit;

PROCEDURE SetBit (VAR c:CHAR; x:LONGINT);
BEGIN	IF ~Bit(c, x) THEN c:= CHR(ORD(c) + ASH(1, x)) END
END SetBit;

PROCEDURE ClearBit (VAR c:CHAR; x:LONGINT);
BEGIN	IF Bit(c, x) THEN c:= CHR(ORD(c) - ASH(1, x)) END
END ClearBit;

PROCEDURE ^ValidPos (x,y:INTEGER): BOOLEAN;


PROCEDURE ExpandState (s:State; VAR se:StateE);
VAR x,y: SHORTINT;
BEGIN
	FOR x:=0 TO SIZE-1 DO
		FOR y:=0 TO SIZE-1 DO
			se[x,y]:= Bit(s.state[y], x)
		END
	END
END ExpandState;


PROCEDURE CompressState (se:StateE; VAR s:State);
VAR x,y: SHORTINT;
BEGIN
	FOR x:=0 TO SIZE-1 DO
		FOR y:=0 TO SIZE-1 DO
			IF se[x,y] THEN SetBit(s.state[y], x)
			ELSE ClearBit(s.state[y], x)
			END
		END
	END
END CompressState;


PROCEDURE CopyState* (from,to:State);
VAR i: INTEGER;
BEGIN
	FOR i:=0 TO SIZE-1 DO to.state[i]:= from.state[i] END;
END CopyState;


(* State Methods *)


PROCEDURE (state:State) MakeCopy*(): Game1.State;
VAR i: INTEGER;
		st: State;
BEGIN
	NEW (st);
	FOR i:=0 TO SIZE-1 DO st.state[i]:= state.state[i] END;
	RETURN st
END MakeCopy;


PROCEDURE (state:State) Value*(): LONGINT;
(* minus no. of murmels *)
VAR i, j: SHORTINT;
		n: LONGINT;
BEGIN
	n:= 0;
	FOR j:=0 TO SIZE-1 DO
		FOR i:=0 TO SIZE-1 DO
			IF Bit(state.state[j], i) THEN DEC(n) END
		END
	END;
	RETURN n
END Value;


PROCEDURE (state:State) MoveIsCorrect* (m:Game1.Move): BOOLEAN;
VAR se: StateE;
BEGIN
	ExpandState (state, se);
	WITH m:Move DO
		RETURN
			se[m.x,m.y] &
			(	((m.dir=RIGHT) & ValidPos(m.x+2, m.y) & se[m.x+1, m.y] & ~se[m.x+2, m.y]) OR
				((m.dir=LEFT) & ValidPos(m.x-2, m.y) & se[m.x-1, m.y] & ~se[m.x-2, m.y])	OR
				((m.dir=UP) & ValidPos(m.x, m.y+2) & se[m.x, m.y+1] & ~se[m.x, m.y+2])	OR
				((m.dir=DOWN) & ValidPos(m.x, m.y-2) & se[m.x, m.y-1] & ~se[m.x, m.y-2])
			)
	END
END MoveIsCorrect;


PROCEDURE (state:State) ExecuteMove* (move:Game1.Move);
VAR se: StateE;
BEGIN
	DisplayMove;
	ExpandState (state, se);
	WITH move:Move DO
		se[move.x, move.y]:= FALSE;
		CASE move.dir OF
			RIGHT:	se[move.x+1, move.y]:= FALSE;	se[move.x+2, move.y]:= TRUE
		|	LEFT:	se[move.x-1, move.y]:= FALSE;	se[move.x-2, move.y]:= TRUE
		|	UP:	se[move.x, move.y+1]:= FALSE;	se[move.x, move.y+2]:= TRUE
		|	DOWN:	se[move.x, move.y-1]:= FALSE;	se[move.x, move.y-2]:= TRUE
		END
	END;
	CompressState (se, state);
END ExecuteMove;


PROCEDURE (state:State) BuildOptions* (VAR list:Game1.List);
VAR m: Move;
	x, y: SHORTINT;	(* polpo: FOR counts with variables, not with fields *)

PROCEDURE Loop;
VAR mel: Game1.MoveEl;
		mn: Move;
		d: SHORTINT;
BEGIN
	FOR d:=0 TO 3 DO
		m.dir:= d;
		IF state.MoveIsCorrect(m) THEN
			NEW (mn);	mn.x:= m.x;	mn.y:= m.y;	mn.dir:= m.dir;
			NEW (mel);	mel.move:= mn;
			Game1.AppendToList (list, mel);
		END
	END;
END Loop;

BEGIN
	state.BuildOptions^ (list);
	NEW (m);
	FOR y:=0 TO 1 DO	m.y:= y;
		FOR x:=2 TO 4 DO	m.x:= x;	Loop
		END
	END;
	FOR y:=2 TO 4 DO	m.y:= y;
		FOR x:=0 TO 6 DO	m.x:= x;	Loop
		END
	END;
	FOR y:=5 TO 6 DO	m.y:= y;
		FOR x:=2 TO 4 DO	m.x:= x;	Loop
		END
	END;
END BuildOptions;


PROCEDURE (s1:State) Equivalent* (s2:Game1.State): BOOLEAN;

PROCEDURE ident (VAR sa,sb:State): BOOLEAN;
(* sa^ = sb^ *)
VAR j: SHORTINT;
BEGIN
	FOR j:=0 TO 6 DO
		IF sa.state[j]#sb.state[j] THEN RETURN FALSE END
	END;
	RETURN TRUE;
END ident;

PROCEDURE identV (VAR sa,sb:State): BOOLEAN;
(* sa^ = vertically inflected sb^ *)
VAR j: SHORTINT;
BEGIN
	FOR j:=0 TO 6 DO
		IF sa.state[j]#sb.state[6-j] THEN RETURN FALSE END
	END;
	RETURN TRUE;
END identV;

PROCEDURE CreateMirrors;
VAR i,j: SHORTINT;
BEGIN
	FOR j:=0 TO 6 DO
		sh.state[j]:= 0X;	sb1.state[j]:= 0X;	sb2.state[j]:= 0X;
	END;
	j:=0;
	LOOP
		FOR i:=2 TO 4 DO
			IF Bit(s2(State).state[j], i) THEN
				SetBit(sh.state[j], 6-i);
				SetBit(sb1.state[i], j);
				SetBit(sb2.state[6-i], 6-j)
			END
		END;
		CASE j OF
			0:	j:=1
		|	1:	j:=5
		|	5:	j:=6
		|	6:	EXIT
		END
	END;
	FOR j:=2 TO 4 DO
		FOR i:=0 TO 6 DO
			IF Bit(s2(State).state[j], i) THEN
				SetBit(sh.state[j], 6-i);
				SetBit(sb1.state[i], j);
				SetBit(sb2.state[6-i], 6-j)
			END
		END
	END
END CreateMirrors;

BEGIN
	WITH s2:State DO
		IF ident(s1,s2) THEN INC(I); RETURN TRUE END;		(* identity *)
		IF identV(s1,s2) THEN INC(V); RETURN TRUE END;		(* vertical symmetry *)
		CreateMirrors;
		IF ident(s1,sh) THEN INC(H); RETURN TRUE END;
		IF identV(s1,sh) THEN INC(HV); RETURN TRUE END;
		IF ident(s1,sb1) THEN INC(B1); RETURN TRUE END;
		IF identV(s1,sb1) THEN INC (B1V); RETURN TRUE END;
		IF ident(s1,sb2) THEN INC(B2); RETURN TRUE END;
		IF identV(s1,sb2) THEN INC(B2V); RETURN TRUE END;
		RETURN FALSE
	END
END Equivalent;


PROCEDURE (state:State) Out*;
VAR x, y: SHORTINT;
BEGIN
	Out.String("   ");	state.Out^;
	FOR y:= 6 TO 0 BY -1 DO
		Out.Ln;	Out.String("   ");
		FOR x:=0 TO 6 DO
			IF Bit(state.state[y], x) THEN Out.Char("X") ELSE Out.Char("0") END;
		END;
	END;
END Out;


(* Move Methods *)


PROCEDURE (move:Move) CreateCopy*(): Game1.Move;
VAR m: Move;
BEGIN
	NEW (m);
	m.x:= move.x;	m.y:= move.y;	m.dir:= move.dir;
	RETURN m
END CreateCopy;


PROCEDURE (move:Move) Out*;
BEGIN
	Out.Char ("(");	Out.Int (move.x, 1);	Out.Char(",");	Out.Int (move.y, 1);	Out.Char(",");
	CASE move.dir OF
		RIGHT:	Out.Char (">")
	|	LEFT:	Out.Char ("<")
	|	UP:		Out.Char ("^")
	|	DOWN:	Out.Char ("V")
	END;
	Out.Char (")");
END Out;


(* Other Exports *)


PROCEDURE SetState* (s:State; full:BOOLEAN);
VAR i: INTEGER;
BEGIN
	IF full THEN
		s.state[0]:= 1CX;	s.state[1]:= 1CX;
		s.state[5]:= 1CX;	s.state[6]:= 1CX;
		s.state[2]:= 7FX;	s.state[3]:= 77X;	s.state[4]:= 7FX;
	ELSE
		FOR i:=0 TO SIZE-1 DO s.state[i]:= 0X END;
	END
END SetState;


PROCEDURE Set* (s:State; x,y:INTEGER);
BEGIN	SetBit(s.state[y], x)
END Set;


PROCEDURE Delete* (s:State; x,y:INTEGER);
BEGIN	ClearBit(s.state[y], x)
END Delete;


PROCEDURE Occupied* (s:State; x,y:INTEGER): BOOLEAN;
BEGIN	RETURN Bit(s.state[y], x)
END Occupied;


PROCEDURE ValidPos (x,y:INTEGER): BOOLEAN;
BEGIN
	RETURN
		(x>=0) & (x<=6) & (y>=0) & (y<=6)	&
		(	((x>=2) & (x<=4)) OR ((y>=2) & (y<=4))	)
END ValidPos;

BEGIN
	NEW (sh);	NEW (sb1);	NEW (sb2);
END Murmel.
