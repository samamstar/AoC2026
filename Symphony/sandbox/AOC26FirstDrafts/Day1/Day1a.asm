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

const newline = 10
const inputterminator = 3
const max0 = s0
const max1 = s1
const max2 = s2
const foundID = s3
const foundSeenCount = s4

; Text segment
or a0, zr, input ; Load pointer to start of input
readloop:
	mov a1, newline
	call util.ReadAsciiBase10
	push a0 ; Preserve input pointer for later
	mov foundID, a1 ; Preserve the ID we found
	; Increment the seen count of the found ID
	lsl a1, a1, 1
	add a1, a1, seentable
	load_16 foundSeenCount, [a1]
	add foundSeenCount, foundSeenCount, 1
	store_16 [a1], foundSeenCount
	; Check if our found ID matches the current maxes
	cmp foundID, max0
	je checksdone
	cmp foundID, max1
	je checksdone
	cmp foundID, max2
	je checksdone
	; Check if our found ID has a higher seen count than any of the existing max seen IDs
	mov a0, max0 ; Lookup the seen count of current max
	call LookupID
	cmp foundSeenCount, a0 ; If foundCount <= maxCount, check next max
	jle checkmax1count
	mov max0, foundID ; Swap in our new max seen ID
	jmp checksdone ; Skip checking other IDs
	checkmax1count:
	mov a0, max1 ; Lookup the seen count of current max
	call LookupID
	cmp foundSeenCount, a0 ; If foundCount <= maxCount, check next max
	jle checkmax2count
	mov max1, foundID ; Swap in our new max seen ID
	jmp checksdone ; Skip checking other IDs
	checkmax2count:
	mov a0, max2 ; Lookup the seen count of current max
	call LookupID
	cmp foundSeenCount, a0 ; If foundCount <= maxCount, done checking
	jle checksdone
	mov max2, foundID ; Swap in our new max seen ID
	
	checksdone:
	pop a0 ; Recall input pointer
	add a0, a0, 1 ; Increment the input pointer to get to the next line
	load_8 t0, [a0] ; If pointing to terminator, halt loop
	cmp t0, inputterminator
	jne readloop

mov a0, max0 ; Multiply our max 3 ids
mov a1, max1
call util.Multiply
mov a1, max2
call util.Multiply
nop ; Just set a breakpoint here and read r1 in base 10 mode for output.
; I should maybe make some proper print functions

; Looks up a given ID's seen count from the table
; ARGUMENTS
; a0 - The ID to lookup
; RETURNS
; a0 - The number of times that ID has been seen
LookupID:
	lsl a0, a0, 1
	add a0, a0, seentable
	load_16 a0, [a0]
	ret

include ../../util

; Data segment
input:
include Day1Input
U8 3 ; Input terminator
seentable:
U8 0 ; Hash tables are easy if you just make the array so large that collisions can't happen :P