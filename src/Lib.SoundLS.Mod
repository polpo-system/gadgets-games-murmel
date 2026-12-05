(************************************************************************

Name          : SoundLS
Zweck         : Sound out of internal loudspeaker as background task
Version       : 1.4
Vorgaenger	: 1.3
Aenderungen   : An neue BTask.BTask Struktur angepasst
Status, Bugs  : -
Autor         : Frank Hrebabetzky
Computer      : PC >=386
Compiler      : Oberon
Betriebssystem: Oberon System 3 Version 2.3.6
Datum         : Mai 2000

************************************************************************)

MODULE SoundLS;

IMPORT
  Oberon, Math, Texts, BTasks, Sound0;

CONST
  SIL      = 0.0;    (* silence *)
  MinFreq* = 19.0;   MaxFreq* = 500000.0;  (* min. intern.val.=2 (sil, stop) *)
  A4       = 440.0;
  TONES   = 12;     OCTAVES = 10;
  c = 0;   cis = 1;   d = 2;   dis = 3;   e = 4;   f = 5;   fis = 6;
  g = 7;   gis = 8;   a = 9;   ais =10;   h =11;
  ON = TRUE;   OFF = FALSE;
  MLEN* = 256;   (** max. melody length incl. stop *)
  sil = 0;   stop = 1;
  cucaracha = "o4c4c4c4f4p8a4p4c4c4c4f4p8a4p20f8f4e4e4d4d4c16p20s";

TYPE
  MelTone   = RECORD                            (* intern. freq. represent.   *)
                freq, len: INTEGER;             (* intern.counterval., tUnits *)
              END;
              (* min. len of 2 required, because 1 is subtracted for pause    *)

VAR
  timerActive-         : BOOLEAN;                (* semaphore, read-only!     *)
  TF                   : ARRAY TONES,OCTAVES OF INTEGER; (* tone frequencies   *)
  beepFreq, beepLen    : INTEGER;			(* intern. freq. represent.   *)
  mtone                : MelTone;
  beeper, player       : BTasks.BTask;
  repeat*              : BOOLEAN;
  aTUnit*, mc, tc, oct : INTEGER;			(* melody, tone count, octave *)
  ams*                 : ARRAY MLEN OF CHAR;	(** active melody string *)

(**Melodies have to be coded as strings like "o4c1d1e1p16f2s" in the following way:
   o4 selects octave no. 4
   c  tone c
   C  tone cis
   d  tone d
   D  tone dis
   and so on. p stands for pause. The number following a tone or pause designates
   its duration in units of aTUnit. It can have one or two decimal places and its
   minimal value is 2 because 1 is subtracted for the pause between 2 tones.
   IF repeat is FALSE, the melody will be played only once, else over and over
   again. The melody can be stopped any time by a call to StopPlay. *)



(*                   H A R D W A R E   C O N T R O L
                     -------------------------------
   polpo: no PC loudspeaker (its ports are not open to a Linux process): a square wave of the
   same frequency goes to the sound device through Sound0, a piece at a time from the task pump;
   the device is closed two seconds after the last tone.
*)

CONST
  Rate = 8000;                                    (* samples per second *)
  Amp = 6000;                                     (* of 32767 *)
  Piece = 400;                                    (* samples written at a time *)
  Idle = 2000;                                    (* ms without tones before the device is closed *)

VAR
  dev: Sound0.Device;
  failed: BOOLEAN;                                (* the device could not be opened *)
  hz, toneMs, left, at, lastUse: LONGINT;         (* frequency, length of the next tone, samples left, samples played *)
  pcm: ARRAY 2 * Piece OF CHAR;
  pumper: BTasks.BTask;

PROCEDURE Pump (bt:Oberon.Task);
VAR i, n, v: LONGINT;
BEGIN
  IF dev = NIL THEN RETURN END;
  IF left > 0 THEN
    n:= left;   IF n > Piece THEN n:= Piece END;
    i:= 0;
    WHILE i < n DO
      IF ODD((at + i) MOD Rate * 2 * hz DIV Rate) THEN v:= -Amp ELSE v:= Amp END;
      pcm[2*i]:= CHR(v MOD 256);   pcm[2*i+1]:= CHR(v DIV 256 MOD 256);
      INC(i)
    END;
    n:= Sound0.WriteSome(dev, pcm, 0, 2*n) DIV 2;
    IF n < 0 THEN left:= 0 ELSE DEC(left, n);   INC(at, n) END;
    lastUse:= Oberon.Time()
  ELSIF Oberon.Time() - lastUse > Idle THEN
    Sound0.Close(dev);   dev:= NIL;   BTasks.Remove(pumper)
  END
END Pump;

PROCEDURE InitTimer;
BEGIN
END InitTimer;



PROCEDURE SetFreq (f:INTEGER);
(* f: the divider of the timer of the PC, 1193180 Hz *)
VAR counter: LONGINT;
BEGIN
  counter:= LONG(f) MOD 10000H;
  IF counter > 1 THEN hz:= 1193180 DIV counter ELSE hz:= 0 END;
  IF hz >= Rate DIV 2 THEN hz:= 0 END   (* above what Rate carries: silence *)
END SetFreq;



PROCEDURE switch (b:BOOLEAN);
(* on: a tone of toneMs ms *)
BEGIN
  IF b & (hz > 0) & ~failed THEN
    IF dev = NIL THEN
      IF ~Sound0.Open("", FALSE, Rate, 1, 16, dev) THEN failed:= TRUE;   RETURN END;
      lastUse:= Oberon.Time();
      BTasks.Install (Pump, "", 20, pumper)
    END;
    left:= Rate * toneMs DIV 1000;   IF left < 8 THEN left:= 8 END;
    at:= 0;   Pump(pumper)
  ELSIF ~b THEN left:= 0
  END
END switch;



(*            C O N V E R S I O N   A N D   I N I T I A L I Z A T I O N
              ---------------------------------------------------------
*)


PROCEDURE IntFreq (f:REAL): INTEGER;
(* Converts frequency to internal representation as in Tone. *)
CONST Counter  = 1193180.0;
VAR v: LONGINT;
BEGIN
  IF f=SIL THEN RETURN sil END;
  v:= ENTIER(Counter/f+0.5);   (* polpo: the 16 bits of the divider as an INTEGER, below 20 Hz the largest *)
  IF v > 0FFFFH THEN v:= 0FFFFH END;
  IF v > MAX(INTEGER) THEN DEC(v, 10000H) END;
  RETURN SHORT(v);
  (* VAL instead SHORT in order to enable values > MAX(INTEGER) *)
END IntFreq;



PROCEDURE CalcToneFreq;
VAR t, o     : INTEGER;
    f, f0, df: REAL;
BEGIN
  (* calculate tone frequencies *)
  df:= Math.exp (Math.ln(2.0)/12.0);
  f0:= A4 * df * df * df / 32.0;          (* = c0 *)
  FOR o:=0 TO OCTAVES-1 DO
    f:= f0;
    FOR t:=0 TO TONES-1 DO
      TF[t,o]:= IntFreq(f);
      f:= f * df;
    END;
    f0:= f0 * 2.0;
  END;
END CalcToneFreq;



(*                                    B E E P
                                      -------
*)

PROCEDURE PlayTone (bt:Oberon.Task);
BEGIN
    IF bt(BTasks.BTask).NCall=1 THEN switch(ON);
    ELSE
      switch(OFF);
      BTasks.Remove(beeper);
      timerActive:= FALSE;
    END;
END PlayTone;



PROCEDURE Beep*;
BEGIN
  (* handle semaphore *)
  IF timerActive THEN HALT(100) END;
  timerActive:= TRUE;
  (* initialize timer *)
  InitTimer;
  SetFreq (beepFreq);   toneMs:= beepLen;
  (* install task *)
  BTasks.Install (PlayTone, "", beepLen, beeper);
END Beep;



PROCEDURE SetBeep*;
(* Get frequency [Hz] and length [ms].
   Example command:
     SetBeep 440.0 1000 
   The next Beep will be of 440 Hz and 1 s. *)
VAR s: Texts.Scanner;
    f: REAL;
BEGIN
  Texts.OpenScanner (s, Oberon.Par.text, Oberon.Par.pos);
  Texts.Scan(s);   f:= s.x;
  IF f<MinFreq THEN f:=MinFreq
  ELSIF f>MaxFreq THEN f:=MaxFreq
  END;
  beepFreq:= IntFreq(f);
  Texts.Scan(s);   beepLen:= SHORT(s.i);
END SetBeep;


PROCEDURE SetBeeper* (f:REAL; t:INTEGER);
(* Set frequency and duration (in ms) for next Beep command. *)
BEGIN
  IF f<MinFreq THEN f:=MinFreq
  ELSIF f>MaxFreq THEN f:=MaxFreq
  END;
  beepFreq:= IntFreq(f);	beepLen:= t;
END SetBeeper;



(*                                  M E L O D Y
                                    -----------
*)


PROCEDURE NextNumber(): INTEGER;
(* Get next number of 1 or 2 places from ams. mc points already to the first place.*)
VAR c1, c2: CHAR;
    i     : INTEGER;
BEGIN
  c1:= ams[mc];   INC(mc);
  i:= ORD(c1) - ORD("0");
  c2:= ams[mc];
  IF (c2>="0") & (c2<="9") THEN
    i:= 10*i + ORD(c2) - ORD("0");
    INC(mc);
  END;
  RETURN i;
END NextNumber;


PROCEDURE NextTone (VAR tone:MelTone);
(* Get next tone from ams. *)
VAR ch: CHAR;
BEGIN
  ch:= ams[mc];	INC(mc);
  WHILE ch="o" DO
    oct:= NextNumber();
    ch:= ams[mc];	INC(mc);
  END;
  IF ch="s" THEN	(*end of melody*)
    tone.freq:= stop;
    RETURN;
  END;
    tone.len:= NextNumber();
  CASE ch OF
   "p": tone.freq:= sil;
   |"c": tone.freq:= TF[c,oct];
   |"C": tone.freq:= TF[cis,oct];
   |"d": tone.freq:= TF[d,oct];
   |"D": tone.freq:= TF[dis,oct];
   |"e": tone.freq:= TF[e,oct];
   |"f": tone.freq:= TF[f,oct];
   |"F": tone.freq:= TF[fis,oct];
   |"g": tone.freq:= TF[g,oct];
   |"G": tone.freq:= TF[gis,oct];
   |"a": tone.freq:= TF[a,oct];
   |"A": tone.freq:= TF[ais,oct];
   |"h": tone.freq:= TF[h,oct];
  END;
END NextTone;


PROCEDURE PlayMelody (bt:Oberon.Task);
(* Background task which actually plays. *)
BEGIN
  (* position within tone *)
  IF tc=0 THEN (*beginning new tone*)
    IF mtone.freq=stop THEN
      IF repeat THEN
        mc:=0;   NextTone (mtone);
      ELSE
        BTasks.Remove (player);
        timerActive:= FALSE;
      END;
      RETURN;
    END;
    IF mtone.freq#sil THEN
      SetFreq (mtone.freq);   toneMs:= LONG(mtone.len - 1) * aTUnit;
      switch(ON);
    END;
    INC(tc);
  ELSIF tc=mtone.len-1 THEN (*end of tone*)
    switch(OFF);
    tc:= 0;
    NextTone (mtone);
  ELSE (*during tone*)
    INC(tc)
  END;
END PlayMelody;



PROCEDURE Play*;
BEGIN
  IF timerActive THEN HALT(100) END;
  timerActive:= TRUE;
  mc:= 0;   tc:= 0;   NextTone(mtone);
  InitTimer;
  BTasks.Install (PlayMelody, "", aTUnit, player);
END Play;


PROCEDURE StopPlay*;
BEGIN
	switch(OFF);
	BTasks.Remove (player);
	timerActive:= FALSE;
END StopPlay;


BEGIN
  CalcToneFreq;
  (* initialize beep parameters *)
  NEW (beeper);	NEW(player);	NEW(pumper);
  beepFreq:= IntFreq(A4);   beepLen:=500;
  aTUnit:= 50;	repeat:=TRUE;
  COPY (cucaracha, ams);
  timerActive:= FALSE;
END SoundLS.

SoundLS.Beep
SoundLS.SetBeep 100.0 1000
SoundLS.Play
SoundLS.StopPlay
