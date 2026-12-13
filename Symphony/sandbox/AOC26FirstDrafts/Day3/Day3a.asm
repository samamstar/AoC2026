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
	const rFieldWidth = s0
	const rFieldHeight = s1
	const rCurrentX = s2
	const rCurrentY = s3
	const rCurrentW = s4
	const rTotal = s5

; Text segment

	; Construct table mask
	; Read out file into 2 dimensional array for easier access
	; for this section:
	; t0 - input pointer
	; t1 - table pointer
	; t2 - general purpose temporary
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
	add rFieldHeight, rFieldHeight, 1 ; Increment field height
	not t2, rowmaskshadow ; t1 = (t1 & rowmask) + rowwidth
	and t1, t1, t2 
	add t1, t1, rowwidth
	load_8 t2, [t0] ; If at EOF, end loop
	cmp t2, ascii.ETX
	jne filereadloop

	; Get field width
	or t0, zr, input
	rowwidthloop:
		add t0, t0, 1
		add rFieldWidth, rFieldWidth, 1
		load_8 t1, [t0]
		cmp t1, ascii.LF
		jne rowwidthloop
	
	; Find square count
	; for(x = 0; x < fw-1; x++)
	not rCurrentX, zr ; load -1 into X coord
	xloop:
		add rCurrentX, rCurrentX, 1 
		sub t0, rFieldHeight, rCurrentX
		cmp t0, 1
		jle donecounting
		; for(y = 0; y < fh-1; y++)
		not rCurrentY, zr ; load -1 into Y coord
		yloop:
			add rCurrentY, rCurrentY, 1 
			sub t0, rFieldHeight, rCurrentY
			cmp t0, 1
			jle xloop ; break by jumping to xloop
			mov a0, rCurrentX ; if ReadCoord(x,y) != ascii.num; continue;
			mov a1, rCurrentY
			call ReadCoord
			cmp a0, ascii.num
			jne yloop
			; for(w = 1; y+w <= fh-1 & x+w <= fw-1; w++)
			mov rCurrentW, 0
			widthloop:
				add rCurrentW, rCurrentW, 1 
				add t0, rCurrentY, rCurrentW ; Break if y+w >= fh
				cmp t0, rFieldHeight
				jge yloop ; Break by returning to the top of yloop
				add t0, rCurrentX, rCurrentW ; Break if x+w >= fw
				cmp t0, rFieldWidth
				jge yloop ; Break by returning to the top of yloop
				mov a0, rCurrentX ; CheckCorners(x,y,w)
				mov a1, rCurrentY
				mov a2, rCurrentW
				call CheckCorners
				add rTotal, rTotal, a0
				jmp widthloop
				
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
	; (presumes TL corner is OK and coordinates are inbound)
	; ARGUMENTS
	; a0 - x coordinate
	; a1 - y coordinate
	; a2 - width
	; RETURNS
	; a0 - bool, true/false on if square exists
	CheckCorners:
		; Prologue
		push s0
		push s1
		push s2
		; Body
		mov s0, a0 ; Preserve arguments
		mov s1, a1
		mov s2, a2
		add a1, s1, s2 ; ReadCoord(x,y+w)
		call ReadCoord
		cmp a0, ascii.num ; If result != num, return 0
		jne squareinvalid
		add a0, s0, s2 ; ReadCoord(x+w,y)
		mov a1, s1
		call ReadCoord
		cmp a0, ascii.num ; If result != num, return 0
		jne squareinvalid
		add a0, s0, s2 ; ReadCoord(x+w,y+w)
		add a1, s1, s2
		call ReadCoord
		cmp a0, ascii.num
		jne squareinvalid
		; Epilogue
		mov a0, 1 ; Return true
		pop s2
		pop s1
		pop s0
		ret
		squareinvalid:
		; Alt Epilogue
		mov a0, 0 ; Return false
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
