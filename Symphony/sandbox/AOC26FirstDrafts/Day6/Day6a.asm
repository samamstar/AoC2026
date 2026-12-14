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
; Locate 3 of the corners (determined by nodes with 2 neighbors)
; Get the distance of every node from each corner
; The center has the same distance from all 4 corners (3? eh optimization is for nerds)
; *should* be O(N) relative to node count, assuming I write everything correctly? Maybe NlogN?

; Also giving up on the JAL calling convention and reverting to the default stack behavior
; It might be slow as balls but it saves a lot of writing

; CONSTANTS
include ../../ascii
const nodewidth 	= 	32
; address constants
const aNextNode 	= 	0x1000 	; node*
const aCornerList 	= 	0x1080 	; node*[4]

; TEXT SEGMENT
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
; Generate distance values for all nodes from each corner
mov a0, 0
call FindDistances
mov a0, 1
call FindDistances
mov a0, 2
call FindDistances
mov a0, 3
call FindDistances
; Finally, loop over every node and identify the one with equal distance values in all 4 slots
const rFMcn		=	t0 ; Find Middle current node
mov rFMcn, 2 ; load start of node heap into cn
lsl rFMcn, t0, 16 
jmp findMiddle_entry
findMiddle: ; for(cn* = &nodes; *cn.id != null; cn+= nodewidth)
	; Check if all 4 distances in cn.distances are equal
	add t2, rFMcn, 20 ; read index (start at distances[1] since we compare against [0])
	add t3, rFMcn, 26 ; stop value
	add flags, rFMcn, 18
	load_16 s0, [flags] ; compare to
	FM_checkMatches:
		load_16 flags, [t2]
		cmp s0, flags
		jne FM_notMiddle
		add t2, t2, 2
		cmp t2, t3
		jb FM_checkMatches
	load_16 a0, [rFMcn] ; load ID of found middle
	call util.Halt
	FM_notMiddle:
	add rFMcn, rFMcn, nodewidth ; cn+= nodewidth
	findMiddle_entry:
	load_16 flags, [rFMcn] ; *cn.id != null
	cmp flags, 0
	jne findMiddle
call util.Halt ; Should never be reached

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
	U8192 0 ; node*[256] for queue scratch space when traversing graph
queueend:
input:
	include Day6Input
	U8 3 ; ETX
; struct node {
;	short id ; Used at the very end of the program to return ID number of node	2 bytes
;	node* neighbors[4] ; Recall ptrs are 4 bytes on this architecture 			16 bytes
;	short distances[4] ; Distances to corners 0-3 (to be populated later) 		8 bytes
; } 26 bytes total
@0x8000
nodeptrs: ; 
	U320000 0 ; Hash table (heh... sorta) of node*
@0x20000 ; Outside 16 bit immediate addressing limit
nodes:
	U8 0 ; IDK how much memory to reserve here so it's just at the end of the program
	; I have 4 megabytes to work with in this CPU it'll be enough