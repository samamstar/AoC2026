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

const r = 114
const o = 111
const y = 121
const g = 103
const b = 98
const v = 118

const inputPtr = s0
const inputLength = s1

or inputPtr, zr, input ; Init input pointer
readloop:
	load_8 t0, [inputPtr] ; Read next character
	add inputPtr, inputPtr, 1
	add inputLength, inputLength, 1
	cmp t0, 0
	jne readloop

sub inputLength, inputLength, 1
mov a0, inputLength
mov a1, 6
call util.Multiply
sub a0, a0, 5
nop

include ../../util
input:
include Day2Input
U8 0