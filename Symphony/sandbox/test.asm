; Personal calling convention constants
const a0 = r1; Argument registers 
const a1 = r2; (caller-saved, and used for returns)
const a2 = r3
const t0 = r4; temp (caller-saved) registers
const t1 = r5
const t2 = r6
const t3 = r7
const t4 = r8
const s0 = r9; safe (callee-saved) registers
const s1 = r10
const s2 = r11
const s3 = r12
const s4 = r13
; sp is considered a callee-saved register
; flags is considered a caller-saved register

const screenoffset = 0x4000


mov a0, 0x1
mov a1, 0xFFFF
lsl a1, a1, 16
or a1, a1, 0xFFFF
call util.Multiply

stop:
jmp stop
U64 0
include util

ascii:
"1234\n"

msg:
"test message"
@0x4000
"All your base are belong to us"
U64 0
U64 0
U64 0
U64 0
"hallo"
