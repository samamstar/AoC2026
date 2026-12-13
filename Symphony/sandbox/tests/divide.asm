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

mov a0, 6
mov a1, 3
call util.Divide
cmp a0, 2
je q0ok
call util.Halt
q0ok:
cmp a0, 2
je q1ok
call util.Halt
q1ok:
nop

include ../util