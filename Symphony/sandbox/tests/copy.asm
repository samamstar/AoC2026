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

mov a0, 0
or a1, zr, source
or a2, zr, zerocopy
call util.Copy
nop
mov a0, 6
or a1, zr, source
or a2, zr, dest
call util.Copy
nop



include ../util
U64 0
U64 0
U64 0
U64 0
U64 0
U64 0

source:
"source"
U64 0
dest:
"destination"
U64 0
zerocopy:
"don't overwrite"