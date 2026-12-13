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
const maxidnumber = 999
const min0 = s0
const min1 = s1
const min2 = s2
const readID = s3
const minCount0 = t2
const minCount1 = t3
const minCount2 = s4

or a0, zr, input ; Load pointer to start of input
readloop:
	mov a1, newline
	call util.ReadAsciiBase10
	; Increment the seen count of the found ID
	lsl a1, a1, 1
	add a1, a1, seentable
	load_16 t0, [a1]
	add t0, t0, 1
	store_16 [a1], t0
	add a0, a0, 1 ; Increment the input pointer to get to the next line
	load_8 t0, [a0] ; If pointing to terminator, halt loop
	cmp t0, inputterminator
	jne readloop

mov minCount0, 200
mov minCount1, 200
mov minCount2, 200
mov readID, 0
findminloop:
	push minCount2 ; I know LookupID doesn't clobber these registers, but I'm trying to keep up
	push minCount1 ; my calling convention. Optimization hurts readability sometimes
	push minCount0
	mov a0, readID
	call LookupID
	pop minCount0
	pop minCount1
	pop minCount2
	; Check if this ID has been seen at all
	cmp a0, 0
	je minchecksdone
	; Compare against the min seen counts
	cmp a0, minCount0
	jge checkmin1
	mov minCount0, a0
	mov min0, readID
	jmp sortmincounts
	checkmin1:
	cmp a0, minCount1
	jge checkmin2
	mov minCount1, a0
	mov min1, readID
	jmp sortmincounts
	checkmin2:
	cmp a0, minCount2
	jge minchecksdone
	mov minCount2, a0
	mov min2, readID
	jmp sortmincounts
	minchecksdone:
	add readID, readID, 1
	cmp readID, maxidnumber
	jle findminloop

mov a0, min0 ; Multiply our min 3 ids
mov a1, min1
call util.Multiply
mov a1, min2
call util.Multiply
nop ; Just set a breakpoint here and read r1 in base 10 mode for output.
; I should maybe make some proper print functions

; Swap around min counts so that 0 is the largest and 2 is the smallest
sortmincounts:
cmp minCount0, minCount1
jge skipswap01
xor min0, min0, min1
xor min1, min0, min1
xor min0, min0, min1
xor minCount0, minCount0, minCount1
xor minCount1, minCount0, minCount1
xor minCount0, minCount0, minCount1
skipswap01:
cmp minCount1, minCount2
jge minchecksdone
xor min1, min1, min2
xor min2, min1, min2
xor min1, min1, min2
xor minCount1, minCount1, minCount2
xor minCount2, minCount1, minCount2
xor minCount1, minCount1, minCount2
jmp minchecksdone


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