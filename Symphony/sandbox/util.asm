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

include ascii

; Copies a0 byte from address a1 to address a2
; ARGUMENTS
; a0 - the number of bytes to copy
; a1 - the address to copy from
; a2 - the address to copy to
; RETURNS
; None
pub Copy:
	add a0, a1, a0 ; a0 holds stop address from the source perspective (Do not copy *a0)
	jmp Copy_wordcopyentry
	Copy_wordcopyloop: ; Copy 4 bytes at a time, increasing source and dest addr as we go
		store_32 [a2], t0
		add a2, a2, 4
		Copy_wordcopyentry:
		load_32 t0, [a1]
		add a1, a1, 4
		cmp a1, a0
		jb Copy_wordcopyloop
	; From here, copy 0-3 bytes from top of t0 to a2
	sub a0, a1, a0 ; remaining byte count to copy. Frees a1
	; assemble mask (inputs 3,2,1,0 map to 0x000000FF, 0x0000FFFF, 0x00FFFFFF, 0xFFFFFFFF)
	lsl a0, a0, 3
	not a1, zr
	lsr a1, a1, a0 ; a1 holds mask
	; use mask to copy final bytes without overwriting bytes out of bounds
	load_32 flags, [a2]
	and flags, flags, a1
	not a1, a1
	and t0, t0, a1
	or flags, flags, t0
	store_32 [a2], flags
ret

; Takes given 32 bit value and returns the ASCII hex interpretation of that number
; ARGUMENTS
; a0 - the number to convert
; RETURNS
; a0 - the low 4 nibbles of the input
; a1 - the high 4 nibbles of the input
pub HexAsciiW:
	; Prologue
	push s1
	; Function body
	mov s1, a0
	lsr a0, a0, 16 ; Put high nibbles into a0 for HW call
	call HexAsciiHW
	mov a1, a0
	and a0, s1, 0xFFFF ; Recall low nibbles for another HW call
	; Epilogue
	pop s1
	; Fall into HexAsciiHW for getting the low nibbles of the input (tail call optimization)

; Takes a given 16 bit input and returns the ascii characters for that value in hex
; ARGUMENTS
; a0 - value
; RETURNS
; a0 - the 4 ASCII bytes representing the input
pub HexAsciiHW:
	mov t1, 0 ; Holds result
	mov t2, 4 ; Loop counter
	HAHW_hexloop:
		and t0, a0, 0xF ; Put next nibble into t0
		lsr a0, a0, 4 ; Shift input down for next loop
		; Convert nibble into a hex byte
		add t0, t0, 0x30 ; Place in numeric range
		cmp t0, 0x39 ; Check if nibble was > 0x9
		jle HAHW_skipnibblealpha
		add t0, t0, 0x7 ; If nibble was > 0x9, place in alpha range
		HAHW_skipnibblealpha:
		lsl t0, t0, 24 ; store ASCII byte to top of result, shifting down as we go
		lsr t1, t1, 8
		or t1, t1, t0
		sub t2, t2, 1 ; check loop count
		cmp t2, 0
		jne HAHW_hexloop
	mov a0, t1
	ret

; Reads a base 10 ASCII numeric string from memory until a non-numeric terminator is found
; ARGUMENTS
; a0 - The address to read from
; RETURNS
; a0 - The address of the terminator
; a1 - The number that was read out
pub ReadAsciiBase10:
	mov t0, a1
	load_8 a1, [a0]
	sub a1, a1, 0x30
	jmp RA_loop_entry
	RA_loop:
		lsl a1, a1, 1 ; Multiply result by 10
		mov t2, a1
		lsl a1, a1, 2
		add a1, a1, t2
		add a1, a1, t1 ; Add read digit to result
		sub a1, a1, 0x30 ; Compensate for ASCII
		RA_loop_entry:
		add a0, a0, 1 ; Advance memory read
		load_8 t1, [a0] ; Check if next digit is non-numeric
		cmp t1, ascii.zero
		jb RA_done
		cmp t1, ascii.nine
		jbe RA_loop
	RA_done:
	ret

; Multiplies 2 given positive numbers, discarding interger overflow
; ARGUMENTS
; a0 - The multiplier
; a1 - The multiplicand
; RETURNS
; a0 - The product
pub Multiply:
	mov t1, a0 ; Preserve multiplier
	mov a0, 0 ; Clear product
	mov t0, 32 ; Init loop count
	M_loop:
		and flags, t1, 1 ; Horrific. But in a good way.
		jne M_skipadd ; Skip forward if bit 0 of t1 was not 1
			add a0, a0, a1 ; Add multiplicand
		M_skipadd:
		lsr t1, t1, 1 ; multiplier /=2
		lsl a1, a1, 1 ; Multiplicand *=2
		sub t0, t0, 1 ; Check if we're done
		cmp t0, 0
		jne M_loop
	ret

; Divides 2 given integers
; ARGUMENTS
; a0 - The numerator
; a1 - The denominator
; RETURNS
; a0 - The quotient
; a1 - The remainder
pub Divide:
;	unsigned int R = N;
	mov t1, a0
;	unsigned int DLB = 1; // Denominator Low Bit
	mov t2, 1
;	if ((int)N < 0)
	cmp a0, 0
	jge Divide_ifNHigh_skip
;		N = 0x80000000;
		mov a0, 1 ; Prevents case where Divide_PositionDenominator never halts because D is
		lsl a0, a0, 31 ; too low to ever exceed N
	Divide_ifNHigh_skip:
;	do
;	{
	Divide_PositionDenominator:
;		D = D << 1;
		lsl a1, a1, 1
;		DLB = DLB << 1;
		lsl t2, t2, 1
;	} while (D < N);
		cmp a1, a0
		jb Divide_PositionDenominator
;	unsigned int Q = 0;
	mov t0, 0
;	do
;	{
	Divide_DivisionLoop:
;		if (R >= D)
		cmp t1, a1
		jb Divide_Skipbit
;		{
;			R -= D;
			sub t1, t1, a1
;			Q = Q | DLB;
			or t0, t0, t2
;		}
		Divide_Skipbit:
;		D = D >> 1;
		lsr a1, a1, 1
;		DLB = DLB >> 1;
		lsr t2, t2, 1
;	} while (DLB != 0);
		cmp t2, 0
		jne Divide_DivisionLoop
;	*Quotient = Q;
	mov a0, t0
;	*Remainder = R;
	mov a1, t1
;	return;
	ret

; Count Leading Zeroes (i.e. number of left side zeroes)
; ARGUMENTS
; a0 - the number to check
; RETURNS
; a0 - The number of zeroes leading after the last 1 (0-32)
pub Clz:
	mov t0, 32
	jmp Clz_loop_entry
	Clz_loop:
		lsr a0, a0, 1
		sub t0, t0, 1
		Clz_loop_entry:
		cmp a0, zr
		jne Clz_loop
	mov a0, t0
	ret

; Spins infinitely to signify a program is done
; ARGUMENTS
; none
; RETURNS
; doesn't
pub Halt:
	jmp Halt