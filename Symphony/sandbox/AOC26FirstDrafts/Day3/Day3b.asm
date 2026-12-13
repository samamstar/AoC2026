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



; Constants
	include ../../ascii
	const rowbits = 8 ; The number of bytes in each row
	const rowwidth = 0x100 ; 1 << rowbits
	const rowmaskshadow = 0x00FF ; rowwidth-1

	; Renamed registers
	const rCurrentX = s0
	const rCurrentY = s1
	const rCurrentSD = s2 ; Skew Down
	const rCurrentSL = s3 ; Skew Left
	const rTotal = s4
	
	; Addresses
	; Unfortunately, to simplify lookups addresses must be stored in constants in the default
	; ISA, at least if I want to use immediates for the address (labels aren't supported)
	const aFieldWidth = 0x0
	const aFieldHeight = 0x4
	

; Text segment

	; Construct table mask
	; Read out file into 2 dimensional array for easier access
	; for this section:
	; t0 - input pointer
	; t1 - table pointer
	; t2 - general purpose temporary
	; t3 - Field height storage
	or t0, zr, input
	or t1, zr, field
	filereadloop:
		load_8 t2, [t0] ; Copy character into table
		store_8 [t1], t2
		add t0, t0, 1
		add t1, t1, 1
		cmp t2, ascii.LF ; Repeat if not at end of line
		jne filereadloop
		; move table pointer to start of next row 
	add t3, t3, 1 ; Increment field height
	not t2, rowmaskshadow ; t1 = (t1 & rowmask) + rowwidth
	and t1, t1, t2 
	add t1, t1, rowwidth
	load_8 t2, [t0] ; If at EOF, end loop
	cmp t2, ascii.ETX
	jne filereadloop
	
	store_32 [aFieldHeight], t3

	; Get field width
	or t0, zr, input
	mov t3, zr
	rowwidthloop:
		add t0, t0, 1
		add t3, t3, 1
		load_8 t1, [t0]
		cmp t1, ascii.LF
		jne rowwidthloop
	store_32 [aFieldWidth], t3
	
	; Find square count
	; for(x = 0; x < fw-1; x++)
	not rCurrentX, zr ; load -1 into X coord
	xloop:
		add rCurrentX, rCurrentX, 1 
		load_32 t1, [aFieldHeight]
		sub t0, t1, rCurrentX
		cmp t0, 1
		jle donecounting
		; for(y = 0; y < fh-1; y++)
		not rCurrentY, zr ; load -1 into Y coord
		yloop:
			add rCurrentY, rCurrentY, 1 
			sub t0, t1, rCurrentY
			cmp t0, 1
			jle xloop ; break by jumping to xloop
			mov a0, rCurrentX ; if ReadCoord(x,y) != ascii.num; continue;
			mov a1, rCurrentY
			call ReadCoord
			cmp a0, ascii.num
			jne yloop
			; for(sd = 1; y+sd < fh; sd++)
			mov rCurrentSD, 0
			sdloop:
				add rCurrentSD, rCurrentSD, 1
				load_32 t1, [aFieldHeight]
				add t0, rCurrentY, rCurrentSD
				cmp t0, t1
				jge yloop
				; for(sl = 0; x-sl >= 0; sl++)
				not rCurrentSL, zr
				slloop:
					add rCurrentSL, rCurrentSL, 1
					cmp rCurrentX, rCurrentSL
					jl sdloop
					mov a0, rCurrentX
					mov a1, rCurrentY
					mov a2, rCurrentSD
					mov t0, rCurrentSL
					call CheckCorners
					add rTotal, rTotal, a0
					jmp slloop
				
	donecounting:
	nop
	call util.Halt
				
			
	include ../../util

	; Reads the byte at a given XY coordinate in the field
	; ARGUMENTS
	; a0 - x coordinate
	; a1 - y coordinate
	; RETURNS
	; a0 - the byte at coordinates given
	ReadCoord:
		lsl a1, a1, rowbits
		add a1, a1, a0
		add a1, a1, field
		load_8 a0, [a1]
		ret
	
	; Checks if a square of given width is valid at the given XY coordinate 
	; (presumes TL corner is OK, but does bounds checking on other corners)
	; ARGUMENTS
	; a0 - x coordinate
	; a1 - y coordinate
	; a2 - skew down
	; t0 - skew left
	; RETURNS
	; a0 - bool, true/false on if square exists
	CheckCorners:
		; Prologue
		push s0
		push s1
		push s2
		push s3
		push s4
		push s5
		; Body
		mov s0, a0 ; Preserve arguments
		mov s1, a1
		mov s2, a2
		mov s3, t0
		load_32 s4, [aFieldWidth] ; Load field width and height (It's a surprise tool that helps
		load_32 s5, [aFieldHeight]
		; no need for bounds check on this first corner, those bounds are checked in loop
		sub a0, s0, s3 ; ReadCoord(x-sl,y+sd)
		add a1, s1, s2
		call ReadCoord
		cmp a0, ascii.num ; If result != num, return 0
		jne squareinvalid
		add a0, s0, s2 ; ReadCoord(x+sd,y+sl)
		cmp a0, s4 ; if(x+sd >= fw) return false;
		jge squareinvalid
		add a1, s1, s3
		cmp a1, s5 ; if(y+sl >= fh) return false;
		jge squareinvalid
		call ReadCoord
		cmp a0, ascii.num ; If result != num, return 0
		jne squareinvalid
		add a0, s0, s2 ; ReadCoord(x-sl+sd,y+sl+sd)
		sub a0, a0, s3
		cmp a0, s4 ; if(x-sl+sd >= fw) return false;
		add a1, s1, s2
		add a1, a1, s3
		cmp a1, s5 ; if(y+sl+sd >= fh) return false;
		jge squareinvalid
		call ReadCoord
		cmp a0, ascii.num
		jne squareinvalid
		; Epilogue
		mov a0, 1 ; Return true
		pop s5
		pop s4
		pop s3
		pop s2
		pop s1
		pop s0
		ret
		squareinvalid:
		; Alt Epilogue
		mov a0, 0 ; Return false
		pop s5
		pop s4
		pop s3
		pop s2
		pop s1
		pop s0
		ret

; Data segment
	input:
	include Day3Input
	U8 3 ; ascii ETX
	@0xFF00
	field:
