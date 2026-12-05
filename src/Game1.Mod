(************************************************************************

Name	: Game1
Purpose	: Search the best (maximum value) moving sequence for a game for one
Version	: 0.0
Predecessor	: -
Changes:	: -
Author	: Frank Hrebabetzky
Computer	: PC >=386
Compiler	: Oberon-2
Operating Syst.	: Native Oberon V2.2
Date	: April 2000

************************************************************************)

MODULE Game1;

IMPORT
	Oberon, Out, BTasks;

CONST
	(* searching strategies *)
	SAMENOOFMOVES*	= 1;	(* compare states with same no. of moves and
					eliminate equivalent ones *)

TYPE
	State* =	POINTER TO StateDesc;
	StateDesc* =	RECORD END;		(* to be extended by client *)
	
	Move* =	POINTER TO MoveDesc;
	MoveDesc* =	RECORD  END;		(* to be extended by client *)
	
	Node =	POINTER TO NodeDesc;	(* polpo: declared after the types it uses, as the compilers but the one of x86 want *)

	ListEl* =	POINTER TO ListElDesc;
	ListElDesc* =	RECORD
			next-:	ListEl	(* allow client to browse a move list *)
		END;
	List* =	RECORD
			first-, last-:	ListEl;	(* enhance efficiency of Append, Concat *)
		END;

	MoveEl* =	POINTER TO MoveElDesc;	(* a Move list forms the branches of a node *)
	MoveElDesc* =	RECORD (ListElDesc)
			move*:	Move;	(* allow client to browse a move list *)
			result:	Node;	(* tree resulting from move *)
		END;

	NodeDesc =	RECORD
			state:	State;
			moves:	List;	(* list of moves to be analyzed *)
			lastMove:	MoveEl;
			parent:	Node;
		END;

	NodeEl =	POINTER TO
		RECORD (ListElDesc)
			node:	Node;
		END;

	BTask* =	POINTER TO BTaskDesc;
	BTaskDesc* =	RECORD (BTasks.BTaskDesc)
			root, leaf:	Node;	(* root of tree; next node to be processed *)
			nextNode:	NodeEl;	(* next node to be processed *)
			compPlane, actPlane:	List;	(* complete plain, actual plain *)
			depth-, width-:	LONGINT;	(* coordinates of actual node *)
			result-:	List;	(* result: move list; public - without header *)
			finState-:	State;	(* final state *)
		END;

VAR
	maxval*:	LONGINT;		(* if a state has this value, the game is won *)


(* State Methods *)


PROCEDURE (state:State) MakeCopy*():State;
BEGIN HALT (100)
END MakeCopy;

PROCEDURE (state:State) Value*(): LONGINT;
BEGIN	HALT (100)
END Value;

PROCEDURE (state:State) MoveIsCorrect* (move:Move): BOOLEAN;
BEGIN	HALT(100)
END MoveIsCorrect;

PROCEDURE (state:State) ExecuteMove* (move:Move);
BEGIN	HALT(100)
END ExecuteMove;

PROCEDURE (state:State) BuildOptions*(VAR list:List);
(* Build a list of possible moves using AppendToList *)
BEGIN
	list.first:= NIL;	list.last:= NIL;
END BuildOptions;

PROCEDURE (s1:State) Equivalent* (s2:State): BOOLEAN;
BEGIN	HALT (100)
END Equivalent;

PROCEDURE (state:State) Out*;
(* For debugging *)
BEGIN
END Out;


(* Move Methods *)


PROCEDURE (move:Move) Out*;
(* For debugging *)
BEGIN
END Out;


(* ListEl Methods *)


PROCEDURE (lel:ListEl) Out*;
BEGIN
END Out;


(* MoveEl Methods *)


PROCEDURE (mel:MoveEl) Out*;
BEGIN	mel.move.Out
END Out;


(* List Procedures *)


PROCEDURE OutList* (list:List);
VAR l: ListEl;
BEGIN
	Out.String("   { ");
	l:= list.first;
	IF l#NIL THEN
		l.Out;	l:= l.next;
		WHILE l#NIL DO
			l.Out;	Out.Char(" ");	l:= l.next
		END
	END;
	Out.Char("}");
END OutList;


PROCEDURE AppendToList* (VAR list:List; lel:ListEl);
BEGIN
	IF list.first=NIL THEN
		list.first:= lel;	list.last:= lel;	lel.next:= NIL
	ELSE
		lel.next:= NIL;
		list.last.next:= lel;
		list.last:= lel
	END
END AppendToList;


(* BTask Procedures *)


PROCEDURE MakeSolution (bt:BTask);
(* Build the list bt.result of moves which leads from bt.root to bt.leaf *)
VAR n: Node;
		mel: MoveEl;
BEGIN
	bt.finState:= bt.leaf.state.MakeCopy(); 
	IF bt.leaf=bt.root THEN RETURN END;
	n:= bt.leaf;
	NEW (mel);	bt.result.last:= mel;	bt.result.first:= mel;
	mel.move:= n.lastMove.move;
	n:= n.parent;
	WHILE n#bt.root DO
		NEW (mel);	mel.move:= n.lastMove.move;
		mel.next:= bt.result.first;
		bt.result.first:= mel;
		n:= n.parent
	END;
END MakeSolution;



(* Search Move Sequence *)


PROCEDURE SearchPlane (bt:Oberon.Task);
(* Strategy for Murmel game.
	Charateristics of the game: Each move removes one ball, so
	1. the number of ball is no measure of the quality of the state,
	2. only states within the same level of the tree (same number of moves) might be equivalent.
	Strategy: build one plane after the other:
	- the last calculated plane is complete in the following sense:
		1. the state of each node is known,
		2. there is a linear list connecting all those nodes ('compPlane').
	- one node after the other of the complete plane is processed in the following way:
		1. build the list of possible moves
		2. if the move list is empty, the leaf pointer is directed to this node; otherwise:
		3. the states resulting from the moves are calculated,
		4. if a state is different from all the states in the actual plane, a new node is added,
		5. if there is another node to be processed in the actual plane, then go on
	- if all nodes of the complete plane are processed, the actual plane becomes the complete one;
	- if there is no actual plane, the game is over and leaf is the final state. *)
VAR m: MoveEl;
		nextNode: Node;
		aNode: NodeEl;
		s: State;
BEGIN
	WITH bt:BTask DO
		nextNode:= bt.nextNode.node;
		(* create list of possible moves *)
		nextNode.state.BuildOptions (nextNode.moves);
		IF nextNode.moves.first=NIL THEN bt.leaf:= nextNode END;
		(* create a node for each move if it leaves to a new state *)
		IF nextNode.moves.first=NIL THEN m:=NIL ELSE m:= nextNode.moves.first(MoveEl) END;
		WHILE m#NIL DO
			(* copy state of actual node to s and execute move on the latter *)
			s:= nextNode.state.MakeCopy();
			s.ExecuteMove (m.move);
			IF bt.actPlane.first=NIL THEN aNode:=NIL ELSE aNode:= bt.actPlane.first(NodeEl) END;
			(* advance with aNode along bt.actnode until a node of actNode is equal to s *)
			WHILE (aNode#NIL) & ~aNode.node.state.Equivalent(s) DO
				IF aNode.next=NIL THEN aNode:=NIL ELSE aNode:= aNode.next(NodeEl) END
			END;
			IF aNode=NIL THEN	(* no equivalent node found *)
				(* reate new node *)
				NEW (m.result);
				m.result.state:= s;
				m.result.lastMove:= m;
				m.result.parent:= nextNode;
				(* append reference to new node to actPlane *)
				NEW (aNode);	aNode.node:= m.result;	AppendToList (bt.actPlane, aNode);
			END;
			IF m.next=NIL THEN m:=NIL ELSE m:= m.next(MoveEl) END;
		END;
		(* determine next actual node *)
		IF bt.nextNode.next=NIL THEN	(* compPlane entirely processed *)
			IF bt.actPlane.first=NIL THEN	(* game over *)
				MakeSolution (bt);
				BTasks.Remove (bt)
			ELSE
				bt.compPlane:= bt.actPlane;
				bt.actPlane.first:= NIL;	bt.actPlane.last:= NIL;
				bt.nextNode:= bt.compPlane.first(NodeEl);
				bt.width:= 0;	INC (bt.depth);
			END
		ELSE bt.nextNode:= bt.nextNode.next(NodeEl);	INC (bt.width);
		END
	END
END SearchPlane;


PROCEDURE SearchBest* (state:State; finval:LONGINT; strategy:INTEGER; bt:BTask);
(* Given a state, search a move sequence seq which results at least in final value finval.
	If finval isn't reached, seq leads to a maximum finval.
	The algorithm is implemented as background task which might be checked for termination. *)
VAR nel: NodeEl;
BEGIN
	(* initialize background task *)
	NEW (bt.root);
	bt.root.state:= state;
	state.BuildOptions (bt.root.moves);
	bt.leaf:= NIL;
	NEW (nel);
	bt.compPlane.first:= nel;	bt.compPlane.last:= nel;	bt.nextNode:= nel;
	nel.node:= bt.root;
	bt.actPlane.first:= NIL;	bt.actPlane.last:= NIL;
	bt.depth:= 0;	bt.width:= 0;
	bt.result.first:= NIL;	bt.result.last:= NIL;
	bt.finState:= NIL;
	(* install background tree browser *)
	CASE strategy OF
		SAMENOOFMOVES:	BTasks.Install (SearchPlane, "", 0, bt)
	END 
END SearchBest;


END Game1.