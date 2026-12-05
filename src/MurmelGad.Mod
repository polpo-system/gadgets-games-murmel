(************************************************************************

Name	: MurmelGad
Purpose	: Model and Viewer for Murmel
Version	: 0.0
Predecessor	: -
Changes:	: -
Author	: Frank Hrebabetzky
Computer	: PC >=386
Compiler	: Oberon-2
Operating Syst.	: Native Oberon V2.2
Date	: April 2000

************************************************************************)
(* Known bugs:
- Trap when play is stopped
*)

MODULE MurmelGad;

IMPORT
	Oberon, Input, Display, Display3, Objects, Gadgets, Attributes,
	Pictures, Rembrandt, In, Out,
	BTasks, SoundLS, Game1, Murmel;

CONST
	(* dimensions *)
	REMPTY =	5;
	RFULL =	8;
	CELLSIZE =	21;
	BORDER =	20;
	FRAME3D =	1;
	(* colors *)
	fieldC =	14;
	cornerC =	12;
	emptyC =	13;
	fullC =	11;
	selC =	2;
	(* mouse buttons *)
	left =	2;
	(* colors *)
	WHITE =	0;
	BLACK =	15;
	(* sheet drawing offset *)
	X0 = 	5;
	Y0 =	5;
	

TYPE
	State* =	POINTER TO StateDesc;
	StateDesc* =	RECORD (Murmel.StateDesc) END;

	Model* =	POINTER TO ModelDesc;
	ModelDesc* =	RECORD (Gadgets.ObjDesc)
			state:	State
		END;
	
	Viewer* =	POINTER TO ViewerDesc;
	ViewerDesc* =	RECORD (Gadgets.FrameDesc)
			playmode, selected:	BOOLEAN;		(* playmode: FALSE: set mode *)
			xsel,ysel:	SHORTINT;
		END;
	
	BTaskP =	POINTER TO
		RECORD (Game1.BTaskDesc)
			state, lastState:	State;
			playButton, flipper:	Objects.Object;
			sheet:	Pictures.Picture;
			sound:	BOOLEAN;
		END;
	BTaskR =	POINTER TO
		RECORD (BTasks.BTaskDesc)
			mel:	Game1.MoveEl;
			reButton:	Objects.Object;
			playfield:	Viewer;
		END;
			


VAR
	mmove:	Murmel.Move;
	player:	BTaskP;
	replayer:	BTaskR;
	xScale:	INTEGER;
	xOld:	LONGINT;


(* Model *)


PROCEDURE CopyModel* (VAR M:Objects.CopyMsg; from,to:Model);
BEGIN
	Gadgets.CopyObject (M, from, to);
	Murmel.CopyState (from.state, to.state);
END CopyModel;


PROCEDURE ModelHandler* (obj:Objects.Object; VAR M:Objects.ObjMsg);
VAR obj0: Model;
BEGIN
	WITH obj:Model DO
		IF M IS Objects.AttrMsg THEN
			WITH M:Objects.AttrMsg DO
				IF (M.id=Objects.get) & (M.name="Gen") THEN
					M.class:= Objects.String;	COPY ("MurmelGad.NewModel", M.s);	M.res:=0
				ELSE Gadgets.objecthandle (obj, M)
				END
			END
		ELSIF M IS Objects.CopyMsg THEN
			WITH M:Objects.CopyMsg DO
				IF M.stamp=obj.stamp THEN M.obj:= obj.dlink	(* copy msg arrives again *)
				ELSE (* first time copy msg arrives *)
					NEW (obj0);
					obj.stamp:= M.stamp;	obj.dlink:= obj0;	CopyModel (M, obj, obj0);
					M.obj:= obj0
				END
			END
		ELSE Gadgets.objecthandle (obj, M)
		END
	END
END ModelHandler;


PROCEDURE NewModel*;
VAR obj: Model;
BEGIN
	NEW (obj);
	obj.handle:= ModelHandler;
	Objects.NewObj:= obj;
	NEW (obj.state);
	Murmel.SetState (obj.state, TRUE);
END NewModel;



(* Viewer *)


PROCEDURE Restore (F:Viewer; Q:Display3.Mask; x,y,w,h:INTEGER);
CONST CS = 2 * CELLSIZE;	(* corner size *)
			rep = Display3.replace;
			offs = BORDER + FRAME3D;
			offset = offs + CELLSIZE DIV 2;
VAR i, j: SHORTINT;
		xm, ym: INTEGER;

PROCEDURE DrawField;
BEGIN
	IF Murmel.Occupied(F.obj(Model).state, i, j) THEN
		IF F.selected & (i=F.xsel) & (j=F.ysel) THEN
			Display3.Circle (Q, selC, Display.solid, xm, ym, RFULL, 1, {Display3.filled}, rep)
		ELSE
			Display3.Circle (Q, fullC, Display.solid, xm, ym, RFULL, 1, {Display3.filled}, rep)
		END
	ELSE Display3.Circle (Q, emptyC, Display.solid, xm, ym, REMPTY, 1, {}, rep)
	END;
END DrawField;

BEGIN
	Display3.FilledRect3D (Q, Display3.topC, Display3.bottomC, fieldC, x, y, w, h, FRAME3D, rep);
	Display3.ReplConst (Q, cornerC, x+offs, y+offs, CS, CS, rep);
	Display3.ReplConst (Q, cornerC, x+offs+5*CELLSIZE, y+offs, CS, CS, rep);
	Display3.ReplConst (Q, cornerC, x+offs, y+offs+5*CELLSIZE, CS, CS, rep);
	Display3.ReplConst (Q, cornerC, x+offs+5*CELLSIZE, y+offs+5*CELLSIZE, CS, CS, rep);
	Display3.Rect (Q, cornerC, Display.solid, x+2, y+2, w-4, h-4, offs-2, rep);
	IF F.obj#NIL THEN
		ym:= y + offset;
		FOR j:=0 TO 1 DO
			xm:= x + offset + 2 * CELLSIZE;
			FOR i:=2 TO 4 DO
				DrawField;	INC (xm, CELLSIZE);
			END;
			INC (ym, CELLSIZE);
		END;
		FOR j:=2 TO 4 DO
			xm:= x + offset;
			FOR i:=0 TO 6 DO
				DrawField;	INC (xm, CELLSIZE);
			END;
			INC (ym, CELLSIZE);
		END;
		FOR j:=5 TO 6 DO
			xm:= x + offset + 2 * CELLSIZE;
			FOR i:=2 TO 4 DO
				DrawField;	INC (xm, CELLSIZE);
			END;
			INC (ym, CELLSIZE);
		END
	END;
	IF Gadgets.selected IN F.state THEN
		Display3.FillPattern (Q, Display3.white, Display3.selectpat, x, y, x, y, w, h, Display.paint)
	END;
END Restore;


PROCEDURE VAttributes (F:Viewer; VAR M:Objects.AttrMsg);
BEGIN
	IF M.id=Objects.get THEN
		IF M.name="Gen" THEN
			M.class:= Objects.String;	COPY ("MurmelGad.NewViewer", M.s);	M.res:= 0
		ELSIF M.name="Play Mode" THEN
			M.class:= Objects.Bool;	M.b:= F.playmode;	M.res:= 0
		ELSE Gadgets.framehandle (F, M)
		END
	ELSIF M.id=Objects.set THEN
		IF (M.name="Play Mode") & (M.class=Objects.Bool) THEN
			F.selected:= FALSE;
			F.playmode:= M.b;	M.res:= 0
		ELSE Gadgets.framehandle (F, M)
		END
	ELSIF M.id=Objects.enum THEN
		M.Enum ("Play Mode");
		Gadgets.framehandle (F, M)
	END;	
END VAttributes;


PROCEDURE GetPosition (x:INTEGER): SHORTINT;
(* Get murmel index corresponding to pixel *)
BEGIN
	RETURN SHORT((x - BORDER - FRAME3D) DIV CELLSIZE)
END GetPosition;


PROCEDURE MouseHandling (F:Viewer; Q:Display3.Mask; mx,my,x,y,w,h:INTEGER);
VAR state: State;
		sx, sy: SHORTINT;		(* state position *)

PROCEDURE Direction(): SHORTINT;
BEGIN
	IF sx=F.xsel+2 THEN
		IF sy=F.ysel THEN	RETURN Murmel.RIGHT	ELSE	RETURN -1 END
	ELSIF sx=F.xsel-2 THEN
		IF sy=F.ysel THEN	RETURN Murmel.LEFT	ELSE	RETURN -1 END
	ELSIF sx=F.xsel THEN
		IF sy=F.ysel+2 THEN RETURN Murmel.UP
		ELSIF sy=F.ysel-2 THEN RETURN  Murmel.DOWN
		ELSE RETURN -1
		END
	ELSE RETURN -1
	END;
END Direction;

BEGIN
	state:= F.obj(Model).state;
	sx:= GetPosition (mx-x);	sy:= GetPosition (my-y);
	IF F.playmode THEN
		IF F.selected THEN	(* second click *)
			F.selected:= FALSE;
			mmove.dir:= Direction();
			IF mmove.dir#-1 THEN
				mmove.x:= F.xsel;	mmove.y:= F.ysel;
				IF state.MoveIsCorrect(mmove) THEN state.ExecuteMove (mmove) END
			END
		ELSE	(* first click *)
			IF Murmel.Occupied (state, sx, sy) THEN
				F.selected:= TRUE;
				F.xsel:= sx;	F.ysel:= sy;
			END
		END
	ELSE (* F in set mode *)
		IF Murmel.Occupied(state, sx, sy) THEN Murmel.Delete (state, sx, sy)
		ELSE Murmel.Set (state, sx, sy)
		END
	END;
	Oberon.FadeCursor (Oberon.Mouse);
	Restore (F, Q, x, y, w, h);
END MouseHandling;


(* polpo: one click is one action: wait until the buttons are released *)
PROCEDURE WaitRelease (VAR M:Oberon.InputMsg);
VAR keys: SET;	X, Y: INTEGER;
BEGIN
	REPEAT
		Input.Mouse (keys, X, Y);	Oberon.DrawCursor (Oberon.Mouse, Oberon.Arrow, X, Y)
	UNTIL keys = {};
	M.res:= 0
END WaitRelease;


PROCEDURE ViewerHandler (F:Objects.Object; VAR M:Objects.ObjMsg);
VAR x, y, w, h: INTEGER;
		Q:			Display3.Mask;
BEGIN
	WITH F:Viewer DO
		IF M IS Display.FrameMsg THEN
			WITH M: Display.FrameMsg DO
				IF (M.F=NIL) OR (M.F=F) THEN	(* msg addressed to this frame *)
					x:= M.x + F.X;	y:= M.y + F.Y;	w:= F.W;	h:= F.H;
					IF M IS Display.DisplayMsg THEN
						WITH M:Display.DisplayMsg DO
							IF M.device=Display.screen THEN
								IF (M.id=Display.full) OR (M.F=NIL) THEN
									Gadgets.MakeMask (F, x, y, M.dlink, Q);
									Restore (F, Q, x, y, w, h);
								ELSIF M.id=Display.area THEN
									Gadgets.MakeMask (F, x, y, M.dlink, Q);
									Display3.AdjustMask (Q, x+M.u, y+h-1+M.v, M.w, M.h);
									Restore (F, Q, x, y, w, h);
								END
							END
						END
					ELSIF M IS Oberon.InputMsg THEN
						WITH M:Oberon.InputMsg DO
							IF (M.id=Oberon.track) & Gadgets.InActiveArea(F,M) & (left IN M.keys) & (F.obj#NIL) THEN
								Gadgets.MakeMask (F, x, y, M.dlink, Q);
								MouseHandling (F, Q, M.X, M.Y, x, y, w, h);
								WaitRelease (M)	(* polpo: the loop sends track messages while the button is held *)
							ELSE Gadgets.framehandle (F, M)
							END
						END
					ELSE Gadgets.framehandle (F, M)
					END
				END
			END
		ELSIF M IS Objects.AttrMsg THEN VAttributes (F, M(Objects.AttrMsg))
		ELSE Gadgets.framehandle (F, M)
		END
	END
END ViewerHandler;


PROCEDURE NewViewer*;
VAR v: Viewer;
BEGIN
	NEW (v);
	v.W:= Murmel.SIZE * CELLSIZE + 2*(FRAME3D + BORDER);	v.H:=v.W;
	v.playmode:= TRUE;	v.selected:= FALSE;
	v.handle:= ViewerHandler;
	Objects.NewObj:= v
END NewViewer;


(* Initialization Commands *)


PROCEDURE Initialize (full:BOOLEAN);
VAR obj: Objects.Object;
		name: ARRAY 32 OF CHAR;
BEGIN
	In.Open;	In.Name (name);
	IF In.Done THEN
		obj:= Gadgets.FindObj (Gadgets.context, name);
		Murmel.SetState (obj(Viewer).obj(Model).state, full);
		Gadgets.Update (obj);
	ELSE
		Out.String("not found: ");	Out.String (name);	Out.Ln
	END
END Initialize;


PROCEDURE Fill*;
BEGIN	Initialize (TRUE)
END Fill;


PROCEDURE Clear*;
BEGIN Initialize (FALSE)
END Clear;


(* Play *)


PROCEDURE DisplayMove;
VAR x: LONGINT;
		xs, ys: INTEGER;
BEGIN
	IF xScale#0 THEN
		x:= player.width DIV xScale;
		IF (x#xOld) OR (x=0) THEN
			xs:= SHORT (x MOD (player.sheet.width DIV 2 - X0));
			ys:= SHORT (x DIV (player.sheet.width DIV 2 - X0));
			Pictures.Dot (player.sheet, WHITE, X0+2*xs+ys, Y0+4*SHORT(player.depth)+ys, Display.replace);
			Gadgets.Update (player.flipper);
			xOld:= x
		END
	END;
	IF (player.sound & ~SoundLS.timerActive) THEN SoundLS.Beep END;
END DisplayMove;


PROCEDURE (player:BTaskP) TermProc;
VAR h, m, s: LONGINT;
BEGIN
	Attributes.SetBool (player.playButton, "Value", FALSE);
	Gadgets.Update (player.playButton);
	Murmel.CopyState (player.state, player.lastState);
	Murmel.CopyState (player.finState(Murmel.State), player.state);
	Gadgets.Update (player.flipper);
	xScale:= 0;
	Game1.OutList (player.result);	Out.Ln;
	s:= (Oberon.Time()-player.tStart) DIV Input.TimeUnit;
	m:= s DIV 60;
	IF m#0 THEN s:= s MOD (60*m) END;
	h:= m DIV 60;
	IF h#0 THEN m:= m MOD (60*h) END;
	Out.String("   I=");	Out.Int(Murmel.I,0);	Out.String("   V=");	Out.Int(Murmel.V,0);
	Out.String("   H=");	Out.Int(Murmel.H,0);	Out.String("   HV=");	Out.Int(Murmel.HV,0);
	Out.String("   B1=");	Out.Int(Murmel.B1,0);	Out.String("   B1V=");	Out.Int(Murmel.B1V,0);
	Out.String("   B2=");	Out.Int(Murmel.B2,0);	Out.String("   B2V=");	Out.Int(Murmel.B2V,0);;
	Out.Ln;
	Out.String("Murmel: ");	Out.Int (h,0);	Out.Char(":");	Out.Int(m,0);	Out.Char("'");
	Out.Int(s,0);	Out.String("''");	Out.Ln;
END TermProc;


PROCEDURE Play*;
(* Play automatically, display result in viewer.
	The name of the viewer is passed as command line parameter. *)
CONST PLAYFIELD = "Playfield";	SHEET = "Reframe";	ICONIZER = "Flipper";
			BUTTON = "PlayButton";
VAR obj: Objects.Object;
		butVal: BOOLEAN;
		xs:	LONGINT;
BEGIN
	(* get xScale *)
	In.Open;	In.LongInt (xs);	xScale:= SHORT (xs);
	(* get button *)
	player.playButton:= Gadgets.FindObj (Gadgets.context, BUTTON);
	IF player.playButton=NIL THEN
		Out.String("not found: ");	Out.String (BUTTON);	Out.Ln;
		RETURN
	END;
	(* stop if button is released *)
	Attributes.GetBool (player.playButton, "Value", butVal);
	IF ~butVal THEN
		BTasks.Remove (player);	RETURN
	END;
	(* get playfield *)
	obj:= Gadgets.FindObj (Gadgets.context, PLAYFIELD);
	IF obj=NIL THEN
		Out.String("not found: ");	Out.String (PLAYFIELD);	Out.Ln;
		RETURN
	END;
	replayer.playfield:= obj(Viewer);
	player.state:= replayer.playfield.obj(Model).state;
	(* get drawing surface *)
	obj:= Gadgets.FindObj (Gadgets.context, SHEET);
	IF obj=NIL THEN
		Out.String("not found: ");	Out.String (SHEET);	Out.Ln;
		RETURN
	END;
	player.sheet:= obj(Rembrandt.Frame).pict;
	IF player.sheet=NIL THEN
		Out.String(SHEET);	Out.String(" has empty pict");	Out.Ln;
		RETURN;
	END;
	
	(* get iconizer *)
	player.flipper:= Gadgets.FindObj (Gadgets.context, ICONIZER);
	IF player.flipper=NIL THEN
		Out.String("not found: ");	Out.String (ICONIZER);	Out.Ln;
		RETURN
	END;
	
	(* init sheet *)
	Pictures.ReplConst (player.sheet, BLACK, 0, 0, player.sheet.width, player.sheet.height, Display.replace);
	Gadgets.Update (player.flipper);
	xOld:= -1;
	
	(* play *)
(**) Murmel.I:=0;	Murmel.V:=0;	Murmel.H:=0;	Murmel.HV:=0;	
(**) Murmel.B1:=0;	Murmel.B1V:=0;	Murmel.B2:=0;	Murmel.B2V:=0;	
	SoundLS.SetBeeper (110.0, 1);
	Game1.SearchBest (player.state, -1, Game1.SAMENOOFMOVES, player);
END Play;


PROCEDURE ReplayProc (bt:Oberon.Task);
BEGIN
	WITH bt:BTaskR DO
		IF bt.mel=NIL THEN
			BTasks.Remove (bt);
			Attributes.SetBool (replayer.reButton, "Value", FALSE);
			Gadgets.Update (replayer.reButton);
			replayer.playfield.selected:= FALSE;
		ELSIF replayer.playfield.selected THEN	(* execute move *)
			replayer.playfield.selected:= FALSE;
			player.state.ExecuteMove (bt.mel.move);
			IF bt.mel.next=NIL THEN bt.mel:= NIL ELSE bt.mel:= bt.mel.next(Game1.MoveEl) END;
			Gadgets.Update (player.flipper);
		ELSE	(* show next move *)
			replayer.playfield.selected:= TRUE;
			replayer.playfield.xsel:= replayer.mel.move(Murmel.Move).x;
			replayer.playfield.ysel:= replayer.mel.move(Murmel.Move).y;
			Gadgets.Update (player.flipper);
		END
	END
END ReplayProc;


PROCEDURE Replay*;
CONST REBUTTON = "ReButton";
VAR singleStep, butVal: BOOLEAN;
		parStr:	ARRAY 8 OF CHAR;
BEGIN
	IF player.active OR (player.result.first=NIL) THEN
		Attributes.SetBool (replayer.reButton, "Value", FALSE);
		Gadgets.Update (replayer.reButton);
		RETURN
	END;
	(* get singleStep *)
	In.Open;	In.String (parStr);	singleStep:= parStr[0]="Y";
	(* get replay button *)
	replayer.reButton:= Gadgets.FindObj (Gadgets.context, REBUTTON);
	IF replayer.reButton=NIL THEN
		Out.String("not found: ");	Out.String (REBUTTON);	Out.Ln;
		RETURN
	END;
	Attributes.GetBool (replayer.reButton, "Value", butVal);
	IF butVal THEN	(* button was pressed *)
		IF replayer.mel=NIL THEN	(* restore state before last play and move *)
			Murmel.CopyState (player.lastState, player.state);
			Gadgets.Update (player.flipper);
			replayer.mel:= player.result.first(Game1.MoveEl);
		END;
		IF singleStep THEN
			player.state.ExecuteMove (replayer.mel.move);
			IF replayer.mel.next=NIL THEN replayer.mel:= NIL
			ELSE replayer.mel:= replayer.mel.next(Game1.MoveEl)
			END;
			Gadgets.Update (player.flipper);
			Attributes.SetBool (replayer.reButton, "Value", FALSE);
			Gadgets.Update (replayer.reButton);
		ELSE
			replayer.playfield.selected:= FALSE;
			BTasks.Install (ReplayProc, "", 1000, replayer)
		END
	ELSE	(* button was released *)
		BTasks.Remove (replayer);
		Attributes.SetBool (replayer.reButton, "Value", FALSE);
		Gadgets.Update (replayer.reButton);
	END
END Replay;


PROCEDURE Sound*;
VAR arg: ARRAY 4 OF CHAR;
BEGIN
	In.Open;	In.Name (arg);
	player.sound:= arg[0]="Y"
END Sound;


BEGIN
	NEW (mmove);
	NEW (player);	NEW (player.lastState);
	NEW (replayer);
	Murmel.DisplayMove:= DisplayMove;
	xScale:= 0;
END MurmelGad.


Gadgets.Insert MurmelGad.NewViewer ~

Gadgets.Link MurmelGad.NewModel ~
