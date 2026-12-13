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

; CONSTANTS
	include ../../ascii
	const maxdepth = 3 ; Maximum number of button presses to use. I suspect part 2 will
	; increase this
	; renamed registers
	const rRA = s5 ; Return address for internal calling convention to this file
	; Maybe I should use a JAL convention more, stack pushes are just SO SLOW for regular calls
	; Addresses 
	const aButtonCount = 0x7f0 ; Stuffe, if you're out there, please let us use labels for  
	const aTotal = 0x7f4 ; memory addresses in the symphony ISA by default. Thank you

; TEXT SEGMENT

; begin by populating the function arrays
const rBN = t0 ; Button number
const rIP = t1 ; InputPTR
const rRB = t2 ; Read Byte
const rCP = t3 ; Command Pointer
mov rBN, 0
or rIP, zr, input
add rIP, rIP, 1 ; seek to first relevant command character
load_8 rRB, [rIP] ; Initial load
inputloop:
	; Monstrous if tree to determine what type of button we read
	cmp rRB, ascii.ast
	jne notmul
		or rCP, zr, ButtonMultiply
		muldivhandler:
		add rIP, rIP, 1 ; seek 1
		load_8 rRB, [rIP] ; read arg for mul
		sub rRB, rRB, 0x30 ; ascii compensation
		add flags, rBN, buttonarg1 ; write to arg array
		store_8 [flags], rRB 
		add rIP, rIP, 4 ; seek to next command character
		jmp buttonloaded
	notmul:
	cmp rRB, ascii.sol
	jne notdiv
		or rCP, zr, ButtonDivide
		jmp muldivhandler
	notdiv:
	cmp rRB, ascii.o
	jne notoct
		or rCP, zr, Buttonoct
		add rIP, rIP, 6 ; seek to next command character
		jmp buttonloaded
	notoct:
	cmp rRB, ascii.b
	jne notbksp
		or rCP, zr, ButtonBackspace
		add rIP, rIP, 7 ; seek to next command character
		jmp buttonloaded
	notbksp:
	sub rRB, rRB, 0x30 ; store value of first arg
	add flags, rBN, buttonarg1
	store_8 [flags], rRB
	add rIP, rIP, 3 ; seek to second arg if ->, or '[' if append
	load_8 rRB, [rIP]
	cmp rRB, ascii.lbrack
	jne notappend
		or rCP, zr, ButtonAppend
		add rIP, rIP, 1 ; seek to next command character
		jmp buttonloaded
	notappend: ; Must be [a->b] type command
		or rCP, zr, ButtonConvert
		sub rRB, rRB, 0x30
		add flags, rBN, buttonarg2
		store_8 [flags], rRB
		add rIP, rIP, 4 ; seek to next command character
	buttonloaded:
	lsl flags, rBN, 2 ; Store function pointer to command array
	add flags, flags, buttoncommand
	store_32 [flags], rCP
	add rBN, rBN, 1 ; Increment button number
	load_8 rRB, [rIP] ; Read next command
	cmp rRB, ascii.ETX
	jne inputloop
; Begin program proper
const rBLC = s0 ; Button loop counter
const rCC = s1 ; Current Code
const rCD = s2 ; Current Depth
const rQH = s3 ; Queue Head
const rQT = s4 ; Queue Tail
store_8 [aButtonCount], rBN ; preserve button count
mov rQH, 1 ; Implicitly storing a 0 at the start of the queue
mov rQT, 0
; This method of pushing values onto the stack is going to result in more duplicated work than
; a proper priority queue, but I'm so sick of writing library code right now
mainloop:
	lsl flags, rQT, 1 ; Load next value from queue
	add flags, flags, queue
	load_16 rCC, [flags]
	add rQT, rQT, 1
	and rQT, rQT, 0xFFFF
	add flags, rCC, codedepths ; Retrieve current depth
	load_8 rCD, [flags]
	add rCD, rCD, 1
	load_8 rBLC, [aButtonCount]
	applybuttonloop:
		sub rBLC, rBLC, 1
		; Load function pointer and args
		lsl flags, rBLC, 2
		add flags, flags, buttoncommand
		load_32 t0, [flags]
		mov a0, rCC
		add flags, rBLC, buttonarg1
		load_8 a1, [flags]
		add flags, rBLC, buttonarg2
		load_8 a2, [flags]
		; Call the Button command
		or rRA, zr, buttoncommandreturn
		jmp t0
		buttoncommandreturn:
		cmp a0, 9999
		jg codetoolarge
		; if depth of found command = 0, it has not yet been discovered. Add code to total
		add t1, a0, codedepths ; t1 holds depth pointer
		load_8 t0, [t1] ; t0 holds found depth
		cmp t0, 0
		jne depthnonzero
			load_32 flags, [aTotal]
			add flags, flags, a0
			store_32 [aTotal], flags
			store_8 [t1], rCD
			mov t0, 0x1234 ; hack to make next statement consider 0 large
		depthnonzero:
		cmp t0, rCD
		jle dontwritedepth
			store_8 [t1], rCD ; if CD < found depth, push found code onto stack for eval
			lsl flags, rQH, 1 ; Push value to queue
			add flags, flags, queue
			store_16 [flags], a0
			add rQH, rQH, 1
			and rQH, rQH, 0xFFFF
		dontwritedepth:
		codetoolarge:
		cmp rBLC, 0
		jne applybuttonloop
	cmp rQH, rQT ; if the queue's head has met its tail, we're done
	jne mainloop
load_32 a0, [aTotal]
jmp util.Halt

; Performs multiplication as described by puzzle text
; ARGUMENTS
; a0 - Current button state
; a1 - The number to multiply by
; RETURNS
; a0 - result
ButtonMultiply:
	call util.Multiply
	jmp rRA

; Performs division as described by puzzle text
; ARGUMENTS
; a0 - Current button state
; a1 - The number to divide by
; RETURNS
; a0 - result
ButtonDivide:
	call util.Divide
	jmp rRA

; Appends a1 to a0 in base 10, as described by puzzle text
; ARGUMENTS
; a0 - Current button state
; a1 - The number to append
; RETURNS
; a0 - result
ButtonAppend:
	; a0*10
	lsl flags, a0, 1
	lsl a0, a0, 3
	add a0, a0, flags
	; append a1 (add, really)
	add a0, a0, a1
	jmp rRA

; Performs the octal transformation to a0 as described by puzzle text
; ARGUMENTS
; a0 - Current button state
; RETURNS
; a0 - result
Buttonoct:
	; Prologue
	push rRA
	; Function body
	mov t0, a0 ; t0 holds input
	mov a0, 0 ; Clear output
	mov t1, 0 ; t1 holds active nibble
	OctLoop:
		and flags, t0, 0x7 ; Extract low 3 bits of input
		lsl flags, flags, t1 ; add extracted bits to correct nibble of output
		or a0, a0, flags
		add t1, t1, 4 ; Move to next active slot
		lsr t0, t0, 3
		cmp t0, 0 ; Check if we've processed whole input
		jne OctLoop
	or rRA, zr, Octreturn ; Call ReadBCD with the value we've prepared in a0
	jmp ReadBCD
	Octreturn:
	; Epilogue
	pop rRA
	jmp rRA

; Converts all instances of a certain digit in the input as described by puzzle text
; ARGUMENTS
; a0 - Current button state
; a1 - The digit to change
; a2 - The digit to change a1 to
; RETURNS
; a0 - result
const BC_tc = s0 ; to change
const BC_ct = s1 ; change to
const BC_dec = rRA ; Decimal version of input
const BC_out = a0 ; output
ButtonConvert:
	; Prologue
	push BC_tc
	push BC_ct
	push rRA
	; Function body
	mov BC_tc, a1
	mov BC_ct, a2
	or rRA, zr, BC_Dabblereturn
	jmp DoubleDabble
	BC_Dabblereturn:
	mov BC_dec, a0 ; Preserve result across function call
	call util.Clz
	and t1, a0, 0xFC ; Shift so that highest occupied nibble is on top of input reg
	lsl BC_dec, BC_dec, t1
	; Loop over every nibble of the button, and if it matches TC, replace with CT
	mov BC_out, 0
	BC_loop:
		lsl BC_out, BC_out, 4
		lsr t0, BC_dec, 28
		cmp t0, BC_tc
		jne BC_dontchange
			mov t0, BC_ct
		BC_dontchange:
		or BC_out, BC_out, t0
		lsl BC_dec, BC_dec, 4
		add t1, t1, 4
		cmp t1, 32
		jl BC_loop
	or rRA, zr, BC_BCDReturn
	jmp ReadBCD
	BC_BCDReturn:
	; Epilogue
	pop rRA
	pop BC_ct
	pop BC_tc
	jmp rRA

; Removes the first digit of the button in base 10, as described by puzzle text
; This is equivalent to //10 in binary
; ARGUMENTS
; a0 - Current button state
; Returns
; a0 - result
ButtonBackspace:
	mov a1, 10
	call util.Divide ; I'm so sure there's a magic number shift-add solution but this is easier
	jmp rRA

; Converts a given binary number into BCD. max input is 99999999
; ARGUMENTS
; a0 - The number to convert
; OUTPUTS
; a0 - The input as converted to BCD
const DD_in = s0 ; Input
const DD_zr = t0 ; Zeroes
const DD_w = t1 ; Width of input
const DD_out = a0 ; Output
const DD_cb = t2 ; Current Bit (of input)
const DD_cn = t3 ; Current Nibble
DoubleDabble:
	; Prologue
	push s0
	; Function body
	mov DD_in, a0
	call util.Clz
	mov DD_zr, a0
	mov flags, 32
	sub DD_w, flags, DD_zr
	lsl DD_in, DD_in, DD_zr
	mov DD_out, 0
	; for( cb = 0; cb < w; cb++)
	mov DD_cb, 0 ; cb = 0
	DD_forbits:
		; for( cn = 0; cn < 32; cn += 4)
		mov DD_cn, 0
		DD_fornibbles:
			lsr flags, DD_out, DD_cn ; Put Current Nibble into flags
			and flags, flags, 0xF
			cmp flags, 5 ; If flags >= 5, do the dabble
			jb DD_skipadd
				mov flags, 3
				lsl flags, flags, DD_cn
				add DD_out, DD_out, flags
			DD_skipadd:
			add DD_cn, DD_cn, 4; For conclusion
			cmp DD_cn, 32
			jb DD_fornibbles
		lsl DD_out, DD_out, 1 ; Put next bit of input into first bit of output
		lsr flags, DD_in, 31
		or DD_out, DD_out, flags
		lsl DD_in, DD_in, 1 ; Move next bit of input into position
		add DD_cb, DD_cb, 1 ; For conclusion
		cmp DD_cb, DD_w
		jb DD_forbits
	; Epilogue
	pop s0
	jmp rRA

; Converts a given BCD number into binary. max input is 99999999
; ARGUMENTS
; a0 - The BCD number to convert
; OUTPUTS
; a0 - The input as converted to binary
const RB_in = s0
const  RB_out = a0
ReadBCD:
	; Prologue
	push s0
	; Function body
	mov RB_in, a0 ; Preserve input
;	unsigned int zeroes = stdc_leading_zeros(in);
	call util.Clz
;	in = in << (zeroes & 0xFC);
	and t0, a0, 0xFC
	lsl RB_in, RB_in, t0
;	unsigned int out = 0;
	mov RB_out, 0
;	while (in > 0)
	jmp RB_loopentry
;	{
	RB_loop:
;		out *= 10;
		lsl flags, RB_out, 1
		lsl RB_out, RB_out, 3
		add RB_out, RB_out, flags
;		out += in >> 28;
		lsr flags, RB_in, 28
		add RB_out, RB_out, flags
;		in = in << 4;
		lsl RB_in, RB_in, 4
		add t0, t0, 4
		RB_loopentry:
		cmp t0, 32
		jl RB_loop
;	}
;	return out;
	; Epilogue
	pop s0
	jmp rRA


include ../../util

; DATA SEGMENT
	; Button info arrays. Leaving space for 16 buttons
@0x600
	buttoncommand: ; Pointer to function for the button. Full words
		U512 0
	buttonarg1: ; Argument for function where appropriate. bytes
		U128 0
	buttonarg2: ; Used only by [a->b]. bytes
		U128 0
	input:
		include Day5Input
		U8 3
		U8 3
		U8 3 ; ascii.ETX
	@0x7F0
		U32 0 ; Button Count
	@0x7F4
		U32 0 ; Total
@0x800
	codedepths:
		U80000 0 ; Reserved space for combos up to 10000, but memory is empty past here anyways
	queue:
		U131072 0 ; If I manage to have 65000 entries at a time in the queue then god help me