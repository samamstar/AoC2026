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
const currentPos = s1
const nextPos = s2
const total = s3

or inputPtr, zr, input ; Init input pointer
readloop:
	load_8 nextPos, [inputPtr] ; Read next character
	; Convert the character to its sequential (0-5) value
	cmp nextPos, r
	jne notr
	mov nextPos, 0
	jmp interpdone
	notr:
	cmp nextPos, o
	jne noto
	mov nextPos, 1
	jmp interpdone
	noto:
	cmp nextPos, y
	jne noty
	mov nextPos, 2
	jmp interpdone
	noty:
	cmp nextPos, g
	jne notg
	mov nextPos, 3
	jmp interpdone
	notg:
	cmp nextPos, b
	jne notb
	mov nextPos, 4
	jmp interpdone
	notb:
	cmp nextPos, v
	jne notv
	mov nextPos, 5
	jmp interpdone
	notv:
	jmp readdone
	interpdone:
	add total, total, nextPos
	sub total, total, currentPos
	cmp currentPos, nextPos
	jl partialloop
	add total, total, 6
	partialloop:
	mov currentPos, nextPos
	add inputPtr, inputPtr, 1
	jmp readloop

readdone:
nop

include ../../util
input:
include Day2Input
U8 0