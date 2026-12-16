; Personal calling convention constants
const a0 = r1; Argument registers 
const a1 = r2; (caller-saved, and used for returns)
const a2 = r3
const t0 = r4; temp (caller-saved) registers
const t1 = r5
const t2 = r6
const t3 = r7
const s0 = r8; safe (callee-saved) registers
const s1 = r9
const s2 = r10
const s3 = r11
const s4 = r12
const s5 = r13
; sp is considered a callee-saved register
; flags is considered a caller-saved register

; Basic program flow:
; Build a graph of the input
; Locate a corner and designate it as the top left (0,0) corner
; Fill the distances from corner0 on the grid as with 6a
; Find the corner that's closest to corner0, designate it as corner1
; Fill the distances from corner1 on the grid
; From the 2 corner information, it is possible to derive the xy coordinates of any node
; Translate important nodes so that node1 overlaps its final position
; Check if node2 and node3 overlap their targets
; If not, apply transformations until they do

; CONSTANTS
include ../../ascii
const nodewidth 	= 	32
const target1x		=	47
const target1y		=	30
const target2x		=	29
const target2y		=	59
const target3x		=	56
const target3y		=	35
const answernode	=	2026
; address constants
const aNextNode 	= 	0x1000 	; node*
const aCornerList	= 	0x1004 	; node* array
const aCorner0		=	0x1004
const aCorner1		=	0x1008
const aCorner2		=	0x100C
const aCorner3		=	0x1010
const aNode1		=	0x1080	; node*
const aNode2		=	0x1084	; node*
const aNode3		=	0x1088	; node*
const aNodeA		=	0x108C	; node*, answer node

; TEXT SEGMENT
U256 0
mov flags, 1
store_16 [18], flags
; Load default values into memory globals
mov flags, 2 ; load 0x10000 into flags
lsl flags, flags, 16
store_32 [aNextNode], flags ; init NextNode
; Build node graph
const rPLip 	= 	s0 ; Process Lines input pointer
const rPLsn 	= 	s1 ; Process Lines source node (node*, not ID)
or rPLip, zr, input
processLines:
	mov a0, rPLip
	call util.ReadAsciiBase10 ; get ID of source node
	mov rPLip, a0 ; preserve pointer, pointed at '-'
	mov a0, a1 ; get node* for source node's ID
	call GetNode
	mov rPLsn, a0 ; preserve source ID
	processDestinations:
		add a0, rPLip, 1 ; get node* for destination node
		call util.ReadAsciiBase10
		mov rPLip, a0 ; preserve pointer, pointed past end of node
		mov a0, a1 ; get destination node*
		call GetNode
		mov a1, rPLsn ; Add neighbor relationship to nodes
		call AddNeighbor
		load_8 flags, [rPLip] ; check if at end of line
		cmp flags, ascii.LF
		jne processDestinations
	add rPLip, rPLip, 1 ; Seek to start of next line
	load_8 flags, [rPLip]
	cmp flags, ascii.ETX
	jne processLines
; Identify the 4 corners by searching all nodes and identifying the ones with 2 neighbors
const rFCcn		=	t0 ; Find Corners current node
const rFCcf		=	t1 ; Find Corners corners found (the number of corners that have been found)
mov rFCcn, 2 ; load start of node heap into cn
lsl rFCcn, t0, 16 
jmp findCorners_entry
findCorners: ; for(cn* = &nodes; *cn.id != null; cn+= nodewidth)
	; Count nulls in cn.neighbors, if nulls == 2 then cn is a corner
	add t2, rFCcn, 2 ; read index
	add t3, rFCcn, 18 ; stop value
	mov s0, 0 ; Null count
	FC_countNulls:
		load_32 flags, [t2]
		cmp flags, 0
		and flags, flags, 1 ; mask out eq bit
		add s0, s0, flags ; +1 if cn.neighbors[t2] == 0, else +0
		add t2, t2, 4
		cmp t2, t3
		jb FC_countNulls
	cmp s0, 2
	jne FC_notCorner
		lsl flags, rFCcf, 2 ; if corner, add to corner array
		add flags, flags, aCornerList
		store_32 [flags], rFCcn 
		add rFCcf, rFCcf, 1
	FC_notCorner:
	add rFCcn, rFCcn, nodewidth ; cn+= nodewidth
	findCorners_entry:
	load_16 flags, [rFCcn] ; *cn.id != null
	cmp flags, 0
	jne findCorners
; Find the corner that is closest to Corner0
mov a0, 0
call FindDistances
mov t0, aCorner1 ; index
mov t1, 0xFFFF ; Min distance found (preloaded with too-high value)
findClosest:
	load_32 t2, [t0]
	add flags, t2, 18
	load_16 t3, [flags]
	cmp t1, t3
	jb notCloser
		mov t1, t3
		mov s0, t2
	notCloser:
	add t0, t0, 4
	cmp t0, aCorner3
	jbe findClosest
store_32 [aCorner1], s0 ; Set Corner1 to the closest corner to Corner0
mov a0, 1 ; Get distances from Corner1
call FindDistances
; Get the important nodes and store pointers to the global location
mov a0, 1
call GetNode
store_32 [aNode1], a0
mov a0, 2
call GetNode
store_32 [aNode2], a0
mov a0, 3
call GetNode
store_32 [aNode3], a0
mov a0, answernode
call GetNode
store_32 [aNodeA], a0
; Calculate the XY positions of each important node (Corner0 is considered to be 0,0)
; y = (d0+d1-(w-1))/2
; x = d0-y
const rCPgw = s0 ; Calculate Position grid width
load_32 flags, [aCorner1] ; gw = Corner1.distances[0] (Equivalent to w-1)
add flags, flags, 18
load_16 rCPgw, [flags]
const rCPni = s1 ; Calculate Position node index
mov rCPni, aNode1
calculatePosition:
	const rCPcn = s2 ; Calculate Position current node
	const rCPd0 = s3 ; Calculate Position distance 0
	const rCPd1 = s4 ; Calculate Position distance 1
	const rCPcy = s5 ; Calculate Position calculated y
	const rCPcx = s4 ; Calculate Positino calculated x
	load_32 rCPcn, [rCPni]
	add flags, rCPcn, 18
	load_16 rCPd0, [flags]
	add flags, rCPcn, 20
	load_16 rCPd1, [flags]
	add rCPcy, rCPd0, rCPd1 ; cy = (d0+d1-gw)>>1
	sub rCPcy, rCPcy, rCPgw
	lsr rCPcy, rCPcy, 1
	add flags, rCPcn, 24 ; cn.y = cy
	store_16 [flags], rCPcy
	sub rCPcx, rCPd0, rCPcy ; cx = d0 - cy
	add flags, rCPcn, 22 ; cn.x = cx
	store_16 [flags], rCPcx
	add rCPni, rCPni, 4 ; End loop
	cmp rCPni, aNodeA
	jbe calculatePosition
; Translate important nodes so that 1 overlaps its final location
const rTNdx = s0 ; Translate Nodes delta x
const rTNdy = s1 ; Translate Nodes delta y
; Get axis deltas
load_32 t0, [aNode1]
add t1, t0, 22 ; calculate delta x
load_16 rTNdx, [t1]
mov flags, target1x
sub rTNdx, flags, rTNdx
store_16 [t1], flags ; write target to x position
add t1, t0, 24 ; calculate delta y
load_16 rTNdy, [t1]
mov flags, target1y
sub rTNdy, flags, rTNdy
store_16 [t1], flags ; write target to y position
load_32 t0, [aNode2]
add flags, t0, 22 ; translate node x
load_16 t1, [flags]
add t1, t1, rTNdx
store_16 [flags], t1
add flags, t0, 24 ; translate node y
load_16 t1, [flags]
add t1, t1, rTNdy
store_16 [flags], t1
load_32 t0, [aNode3]
add flags, t0, 22 ; translate node x
load_16 t1, [flags]
add t1, t1, rTNdx
store_16 [flags], t1
add flags, t0, 24 ; translate node y
load_16 t1, [flags]
add t1, t1, rTNdy
store_16 [flags], t1
load_32 t0, [aNodeA]
add flags, t0, 22 ; translate node x
load_16 t1, [flags]
add t1, t1, rTNdx
store_16 [flags], t1
add flags, t0, 24 ; translate node y
load_16 t1, [flags]
add t1, t1, rTNdy
store_16 [flags], t1
; Perform the possible transformations until a match is found 
; 8 possible states: 4 rotations * 2 mirrorings
call VerifyAnswer
call RotateNodes
call VerifyAnswer
call RotateNodes
call VerifyAnswer
call RotateNodes
call VerifyAnswer
; mirror Nodes
; new x = 2*center.x - node.x
load_32 flags, [aNode1]
add flags, flags, 18
load_16 t0, [flags]
lsl t0, t0, 1 ; precalc 2*center.x
mov t1, aNode2
mirrorLoop:
	load_32 t2, [t1]
	add t2, t2, 22
	load_16 flags, [t2]
	sub flags, t0, flags
	store_16 [t2], flags
	add t1, t1, 4
	cmp t1, aNodeA
	jbe mirrorLoop
call VerifyAnswer
call RotateNodes
call VerifyAnswer
call RotateNodes
call VerifyAnswer
call RotateNodes
call VerifyAnswer
jmp util.Halt ; Shouldn't be reached I hope

; Rotates nodes 2, 3, and A about node 1 90 degrees widdershins
; ARGUMENTS
; none
; RETURNS
; none
RotateNodes:
	; to rotate CCW:
	; new x = center.x - node.y + center.y
	; new y = center.y + node.x - center.x
	const rRNni = t0 ; Rotate Nodes node index
	const rRNxd = t1 ; Rotate Nodes x delta (precalc center.x+center.y)
	const rRNyd = t2 ; Rotate Nodes y delta (precalc center.y-center.x)
	load_32 flags, [aNode1]
	add flags, flags, 22
	load_16 rRNxd, [flags]
	add flags, flags, 2 ; 24 total
	load_16 flags, [flags] ; hold center.y temporarily
	sub rRNyd, flags, rRNxd
	add rRNxd, rRNxd, flags
	mov rRNni, aNode2
	RN_loop:
		const rRNcn = t3 ; Rotate Nodes current node
		const rRNxt = a0 ; Rotate Nodes x temp
		const rRNyt = a1 ; Rotate Nodes y temp
		load_32 rRNcn, [rRNni]
		; Pretty sure I could save some address math with using word loads for 2 adjacent
		; half-words. But that invites mistakes I think. Better to have something that works
		add flags, rRNcn, 22
		load_16 rRNxt, [flags] ; xt = cn.x
		add flags, rRNcn, 24
		load_16 rRNyt, [flags] ; yt = cn.y
		add rRNxt, rRNxt, rRNyd ; xt = xt - yd
		add flags, rRNcn, 24
		store_16 [flags], rRNxt
		sub rRNyt, rRNxd, rRNyt
		add flags, rRNcn, 22
		store_16 [flags], rRNyt
		add rRNni, rRNni, 4
		cmp rRNni, aNodeA
		jbe RN_loop
	ret

; Gets a node with a given ID using the nodeptrs array. If the node does not already exist
; it is created
; ARGUMENTS
; a0 - the node ID
; RETURNS
; a0 - the address of the node corresponding to the given ID
GetNode:
	mov t0, a0 ; preserve ID
	lsl t1, a0, 2 ; ptr = nodeptrs[ID]
	add t1, t1, nodeptrs
	load_32 a0, [t1]
	cmp a0, 0 ; if (ptr != null): return
	jne GN_ok
		load_32 a0, [aNextNode] ; ptr = NextNode
		store_16 [a0], t0; ptr.id = ID
		add flags, a0, nodewidth
		store_32 [aNextNode], flags ; NextNode += 32 (only needs 26 but muh alignement)
		store_32 [t1], a0 ; nodeptrs[ID] = ptr
	GN_ok:
	ret ; return ptr

; Adds a neighbor relationship to 2 nodes
; ARGUMENTS
; a0 - node* for the first neighbor
; a1 - node* for the second neighbor
; RETURNS
; a0 - a0 input
; a1 - a1 input
AddNeighbor:
	add t0, a0, 2 ; t0 = a0.neighbors*
	jmp AN_loop0_entry
	AN_loop0: ; Seek to first null in a0.neighbors
		add t0, t0, 4
		AN_loop0_entry:
		load_32 t1, [t0]
		cmp t1, a1 ; if neighbor link already exists, return
		je AN_done
		cmp t1, 0
		jne AN_loop0
	store_32 [t0], a1 ; add first -> second link
	add t0, a1, 2 ; t0 = a1.neighbors*
	jmp AN_loop1_entry
	AN_loop1: ; Seek to first null in a1.neighbors
		add t0, t0, 4
		AN_loop1_entry:
		load_32 t1, [t0]
		cmp t1, 0 ; no check for link already existing, I have faith I won't mess up the pairs
		jne AN_loop1
	store_32 [t0], a0 ; add second -> first link
	AN_done:
	ret

; Counts the number of neighbors a node has
; ARGUMENTS
; a0 - The node
; RETURNS
; a0 - The number of neighbors the node has
CountNeighbors:
	add t0, a0, 2 ; read index
	add t1, a0, 18 ; stop index
	mov a0, 0 
	CN_loop:
		load_32 flags, [t0]
		cmp flags, 0
		je CN_done
		add a0, a0, 1
		add t0, t0, 4
		cmp t0, t1
		jb CN_loop
	CN_done:
	ret

; Checks if nodes 1, 2, and 3 all match their final positions, then loads the final answers
; into a0 and a1 for the xy of the answer node
; ARGUMENTS
; none
; RETURNS
; none
VerifyAnswer:
	load_32 t0, [aNode1]
	add flags, t0, 22
	load_16 flags, [flags]
	cmp flags, target1x
	jne VA_wrong
	load_32 t0, [aNode1]
	add flags, t0, 24
	load_16 flags, [flags]
	cmp flags, target1y
	jne VA_wrong
	load_32 t0, [aNode2]
	add flags, t0, 22
	load_16 flags, [flags]
	cmp flags, target2x
	jne VA_wrong
	load_32 t0, [aNode2]
	add flags, t0, 24
	load_16 flags, [flags]
	cmp flags, target2y
	jne VA_wrong
	load_32 t0, [aNode3]
	add flags, t0, 22
	load_16 flags, [flags]
	cmp flags, target3x
	jne VA_wrong
	load_32 t0, [aNode3]
	add flags, t0, 24
	load_16 flags, [flags]
	cmp flags, target3y
	jne VA_wrong
	load_32 t0, [aNodeA]
	add flags, t0, 22
	load_16 a0, [flags]
	load_32 t0, [aNodeA]
	add flags, t0, 24
	load_16 a1, [flags]
	jmp util.Halt
	VA_wrong:
	ret

; Populates the distance values for every node from the given corner
; ARGUMENTS
; a0 - the corner # to check distances from
; RETURNS
; none
const rFDcorner	=	a0; corner number
FindDistances:
	; prologue
	push s0
	; function body
	; Initialize queue
	const rFDqh		=	t0 ; queue head
	const rFDqt		=	t1 ; queue tail
	add rFDqt, zr, queue ; Tail = &queue[0]
	add rFDqh, rFDqt, 4 ; Head = &queue[1]
	lsl flags, rFDcorner, 2 ; queue[0] = CornerList[cn]
	add flags, flags, aCornerList
	load_32 flags, [flags]
	store_32 [rFDqt], flags
	; while entries exist in queue, dequeue an entry and do a distance check on its neighbors
	FD_checknode:
		; dequeue 
		const rFDcn	=	t2 ; current node
		load_32 rFDcn, [rFDqt]
		add rFDqt, rFDqt, 4
		or flags, zr, queueend
		cmp rFDqt, flags
		jb FD_nowraptail ; if tail >= end of queue, wraparound
			or rFDqt, zr, queue
		FD_nowraptail:
		const rFDcd = t3 ; current distance
		; cd = cn.distances[corner]
		lsl flags, rFDcorner, 1
		add flags, flags, 18
		add flags, flags, rFDcn
		load_16 rFDcd, [flags]
		add rFDcd, rFDcd, 1 ; cd += 1
		; loop over cd.neighbors
		const rFDni = a1 ; Neighbor index
		add rFDni, rFDcn, 2
		FD_checkneighbors:
			const rFDnn = a2 ; Neighbor node
			load_32 rFDnn, [rFDni] ; na = cn.neighbors[ni]
			cmp rFDnn, 0 ; break if no more neighbors
			je FD_neighborsdone
			lsl flags, rFDcorner, 1
			add flags, flags, 18
			const rFDndp = s0 ; Neighbor Distance Pointer
			add rFDndp, flags, rFDnn
			load_16 flags, [rFDndp]
			cmp flags, 0 ; if nn distance != 0, it has already been checked
			jne FD_neighborOK
				store_16 [rFDndp], rFDcd ; nn.distances[corner] = cd
				; enqueue nn
				store_32 [rFDqh], rFDnn
				add rFDqh, rFDqh, 4
				or flags, zr, queueend
				cmp rFDqh, flags
				jb FD_nowraphead ; if head >= end of queue, wraparound
					or rFDqh, zr, queue
				FD_nowraphead:
			FD_neighborOK:
			add rFDni, rFDni, 4
			add flags, rFDcn, 18
			cmp rFDni, flags
			jb FD_checkneighbors
		FD_neighborsdone:
		cmp rFDqt, rFDqh ; Check if queue is empty
		jne FD_checknode
	; epilogue
	pop s0
	ret

include ../../util

; DATA SEGMENT
@0x1000
	U2048 0 ; Reserve 256 bytes for globals
queue:
	U16384 0 ; node*[256] for queue scratch space when traversing graph
queueend:
input:
	include Day6Input
	U8 3 ; ETX
; struct node {
;	short id ; Used at the very end of the program to return ID number of node	2 bytes
;	node* neighbors[4] ; Recall ptrs are 4 bytes on this architecture 			16 bytes
;	short distances[2] ; Only 2 distances for this part							4 bytes
;	short xPos 																	2 bytes
;	short yPos																	2 bytes
; } 																			26 bytes total
@0x8000
nodeptrs: ; 
	U320000 0 ; Hash table (heh... sorta) of node*
@0x20000 ; Outside 16 bit immediate addressing limit
nodes: ; Heap for nodes
	U8 0 ; IDK how much memory to reserve here so it's just at the end of the program
	; I have 4 megabytes to work with in this CPU it'll be enough