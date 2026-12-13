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

; Algorithm design (PseudoCishKinda):
;	total = 0
;	*InputPointer = input
;	for (i = 0; IP* != ascii.ETX; IP++ i++){ ; Copy barcode into dedicated buffer
;		barcode[i] = IP*
;		if((IP+1)* == ascii.LF){
;			IP++
;		}
;	}
;	BarcodeLength = i - 1
;	for (InstructionsLength = 1; true ; IL++){ ; Loop for every possible length of 
;			; instruction list, start low. No halt condition we don't need that here
;		for (i = 0; i < IL; i++){ ; populate instructions array
;			instructions[i] = '?'
;		}
;		Instructions Index = IL-1 ; Prepopulate with value that will be reset to 0
;		for (BarcodeIndex = 0; BI < BL + 1; BI++){
;			II++
;			if (II >= IL){
;				II=0
;			}
;			CurrentChar = barcode[BI]
;			if (CC == '?'){
;				continue
;			}
;			if (CC != instructions[II]){
;				if (instructions[II] == '?'): ; Fill in instructions as we go
;					instructions[II] = CC
;					continue
;				goto instructionsinvalid ; A little evil but whatevs
;			}
;		}
;		total += IL ; Fallen into if instructions OK
;		break
;		instructionsinvalid: 
;	}
;print(total)

; Constants
	include ../../ascii
	; renamed registers
	const rIP = s0 ; Input pointer
	const rBL = s1 ; Barcode length
	const rIL = s2 ; Instructions length
	const rII = s3
	const rBI = s4
	const rTotal = s5

; Text segment
;	total = 0
	mov rTotal, 0
;	*InputPointer = input
	or rIP, zr, input
;	for (i = 0; IP* != ascii.ETX; IP++ i++){ ; Copy barcode into dedicated buffer
	mov t0, 0 ; i = 0
	jmp for1_entry
	for1:
;		barcode[i] = IP*
		load_8 flags, [rIP]
		add t1, t0, barcode
		store_8 [t1], flags
;		if((IP+1)* == ascii.LF){
		add flags, rIP, 1
		load_8 flags, [flags]
		cmp flags, ascii.LF
		jne if2_skip
;			IP++
			add rIP, rIP, 1
;		}
		if2_skip:
		add rIP, rIP, 1 ; IP++
		add t0, t0, 1 ; i++
		for1_entry:
		; IP* != ascii.LF
		load_8 flags, [rIP]
		cmp flags, ascii.ETX
		jne for1
;	}
	sub rBL, t0, 1 ; BarcodeLength = i - 1
;	for (InstructionsLength = 1; true ; IL++){ ; Loop for every possible length of 
;			; instruction list, start low. No halt condition we don't need that here
	mov rIL, 1 ; InstructionsLength = 1
	for2: ; No need for entry label, no condition to check
;		for (i = 0; i < IL; i++){ ; populate instructions array
		mov t0, 0 ; i = 0
		mov t1, ascii.quest ; load constant once
		jmp for3_entry
		for3:
;			instructions[i] = '?'
			add flags, t0, instructions
			store_8 [flags], t1
			add t0, t0, 1 ; i++
			for3_entry:
			; i < IL
			cmp t0, rIL
			jl for3
;		}
;		Instructions Index = IL-1 ; Prepopulate with value that will be reset to 0
		sub rII, rIL, 1
;		for (BarcodeIndex = 0; BI < BL; BI++){
		mov rBI, 0 ; BarcodeIndex = 0
		jmp for4_entry
		for4:
;			II++
			add rII, rII, 1
;			if (II >= IL){
			cmp rII, rIL
			jl if0_skip
;				II=0
				mov rII, 0
;			}
			if0_skip:
;			CurrentChar = barcode[BI]
			add flags, rBI, barcode
			load_8 t0, [flags] ; CC
;			if (CC == '?'){
			cmp t0, ascii.quest
			je for4_postamble
;				continue
;			}
;			if (CC != instructions[II]){
			add t2, rII, instructions
			load_8 t1, [t2]
			cmp t0, t1
			je if1_skip
;				if (instructions[II] == '?'): ; Fill in instructions as we go
				cmp t1, ascii.quest
				jne instructionsinvalid ; goto instructionsinvalid
;					instructions[II] = CC
					store_8 [t2], t0
;					continue
;			}
			if1_skip:
			for4_postamble:
			add rBI, rBI, 1 ; BI++
			for4_entry:
			; BI < BL + 1
			add flags, rBL, 1
			cmp rBI, flags
			jl for4
;		}
;		total += IL ; Fallen into if instructions OK
		add rTotal, rTotal, rIL
;		break
		jmp for2_break
		instructionsinvalid: 
		add rIL, rIL, 1 ; IL++
		jmp for2
;	}
	for2_break:
;	print(total)
	call util.Halt

clearbuffers:
	or flags, zr, barcode
	store_32 [flags], zr
	add flags, flags, 4
	store_32 [flags], zr
	add flags, flags, 4
	store_32 [flags], zr
	add flags, flags, 4
	store_32 [flags], zr
	or flags, zr, instructions
	store_32 [flags], zr
	add flags, flags, 4
	store_32 [flags], zr
	ret

include ../../util

; Data segment

	@0x0300
	"instructions:"
	instructions: ; array	
	@0x8000
	"barcode:"
	barcode: ; array
	@0xFFFF
	input:
	include Day4Input
	U8 3 ; ascii ETX