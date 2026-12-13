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

; Algorithm design (Pseudopythonkindasortamaybe):
; wow, looking at this again later I really needed to dumb it down more. "in!?"
; total = 0
; for line in file:
;	barcode = line 
;	barcodecharacters = []
;	for character in barcode:
;		if character == ?:
;			continue
;		if character not in barcodecharacters:
;			barcodecharacters.append(character)
;	if barcodecharacters.len == 0: ; Edge case all ?
;		total += 1
;		break
;	instructions = [0]
;	while(True):
;		nextCode(instructions, barcodecharacters)
;		if verifyCode(instructions, barcode):
;			break
;	total += instructions.len
; print(total)
; 
; nextCode(instructions, barcodecharacters):
; 	i = instructions.len - 1
;	while(instructions[i] == barcodecharacters.len & i >= 0):
;		instructions[i] = 0
;		i--
;	if(i<0):
;		instructions.append(0)
;		return
;	instructions[i] = instructions[i]+1
;
; verifyCode(instructions, barcodecharacters, barcode):
;	ip = 0
;	for character in barcode:
;		if(barcodecharacters[ip] != character):
;			return false
;		ip++
;		if(ip >= barcodecharacters.len):
;			ip = 0
;	return true
; 

; Constants
	include ../../ascii
	const terminator = 0xFE
	; renamed registers
	const rTotal = s5
	const rIP = s0 ; Input pointer
	const rIL = s1 ; Instructions length
	const rBCL = s2 ; Barcode Characters Length

; Text segment

	; total = 0 ; Implicit
	; for line in file:
	or rIP, zr, input
	inputloop:
	;	barcode = line 
		or t0, zr, barcode
		readbarcodeloop:
			load_8 t1, [rIP]
			store_8 [t0], t1
			add rIP, rIP, 1
			add t0, t0, 1
			cmp t1, ascii.LF
			jne readbarcodeloop
		load_8 t1, [t0]; if pointing at EOF, break
		cmp t1, ascii.ETX
		je inputloopdone
		sub t0, t0, 1 ; add terminator to end of barcode
		mov t1, terminator
		store_8 [t0], t1
	;	barcodecharacters = []
		or t0, zr, barcodecharacters ; Store terminator character at start of string
		mov t1, terminator
		store_8 [t0], t1
	;	for character in barcode:
		or t0, zr, barcode ; t0 holds pointer into barcode
		jmp charactersloopentry
		charactersloop:
	;		if character == ?:
	;			continue
			cmp t1, ascii.quest
			je charactersloopentry
	;		if character not in barcodecharacters:
	;			barcodecharacters.append(character)
			not flags, zr ; li flags, -1
			add t2, flags, barcodecharacters ; Start pointer before array so first add
			; works
			barcodecharactersexistsloop:
				add t2, t2, 1
				load_8 t3, [t2]
				cmp t3, t1
				je charactersloopentry ; break if character is already present
				cmp t3, terminator
				jne barcodecharactersexistsloop
			store_8 [t2], t1
			add t2, t2, 1
			mov t1, terminator
			store_8 [t2], t1 
			; for loop header
			charactersloopentry: 
			load_8 t1, [t0] ; t1 holds character
			add t0, t0, 1
			cmp t1, terminator
			jne charactersloop
		; Determine characters length
		or t0, zr, barcodecharacters
		barcodecharacterslengthloop:
			load_8 flags, [t0]
			add t0, t0, 1
			cmp flags, terminator
			jne barcodecharacterslengthloop
		sub rBCL, t0, barcodecharacters
		sub rBCL, rBCL, 1
	;	if barcodecharacters.len == 0: ; Edge case for all ?
	;		total += 1
	;		break
		or t0, zr, barcodecharacters
		load_8 flags, [t0]
		cmp flags, terminator
		jne notallquest
			add rTotal, rTotal, 1
			jmp inputloop
		notallquest:
	;	instructions = []
;		or t0, zr, instructions ; Store terminator character at start of string
;		mov t1, terminator
;		store_8 [t0], t1
		mov rIL, 0
	;	while(True):
		codecheckloop:
			; Just gonna inline nextCode, it was a function to help my brain earlier
		; 	i = instructions.len - 1
			sub t0, rIL, 1; t0 holds i
		;	while(instructions[i] == barcodecharacters.len & i >= 0):
			codeadvanceloop:
				cmp t0, 0 ; break i < 0
				jl codeadvancedone
				add flags, t0, instructions ; break instructions[i] != barcodecharacters.len
				load_8 flags, [flags]
				cmp flags, rBCL
				jne codeadvancedone
		;		instructions[i] = 0
				add flags, t0, instructions
				store_8 [flags], zr
		;		i--
				sub t0, t0, 1
				jmp codeadvanceloop
			codeadvancedone:
		;	if(i<0):
			cmp t0, 0
			jge skipappend
		;		instructions.append(0)
				add t0, rIL, instructions
				store_8 [t0], zr
				add rIL, rIL, 1
				jmp nextcodedone
			skipappend:
		;	else:
		;		instructions[i] = instructions[i]+1
				add t1, rIL, instructions
				load_8 flags, [t1]
				add t1, t1, 1
				store_8 [flags], t1
			nextcodedone:
		; verifyCode(instructions, barcodecharacters, barcode):
		;	ip = 0
			mov t0, 0 ; ip will be in t0
		;	for character in barcode:
			or t1, zr, barcode ; t1 is pointer into barcode
			jmp verifyloopentry
			verifyloop:
		;		if(barcodecharacters[ip] != character):
		;			return false
				add flags, t0, instructions
				load_8 flags, [flags]
				cmp flags, t2
				jne codecheckloop ; Equivalent to return false in pseudo
		;		ip++
				add t0, t0, 1
		;		if(ip >= barcodecharacters.len):
		;			ip = 0
				cmp t0, rBCL
				jl skipipreset
					mov t0, 0
				skipipreset:
				add t1, t1, 1 ; Increment barcode pointer
				verifyloopentry:
				load_8 t2, [t1] ; t2 holds character
				cmp t2, terminator
				jne verifyloop
		;	return true
		;		if verifyCode(instructions, barcode):
		;			break
			;jmp codecheckloop ; While True
	nop
	;	total += instructions.len
	jmp inputloop
	
	inputloopdone:
	nop
	; print(total)
	; 
	; nextCode(instructions, barcodecharacters):
	; 	i = instructions.len - 1
	;	while(instructions[i] == barcodecharacters.len & i >= 0):
	;		instructions[i] = 0
	;		i--
	;	if(i<0):
	;		instructions.append(0)
	;		return
	;	instructions[i] = instructions[i]+1
	;
	; verifyCode(instructions, barcodecharacters, barcode):
	;	ip = 0
	;	for character in barcode:
	;		if(barcodecharacters[ip] != character):
	;			return false
	;		ip++
	;		if(ip >= barcodecharacters.len):
	;			ip = 0
	;	return true


; Data segment
	@0x0800 
	@0x0880
	"characters: "
	barcodecharacters: ; String of bytes, 0xFE terminated
	@0x0900
	"barcode: "
	barcode: ; String of bytes, ascii.LF terminated
	@0x0A00
	"instructions: "
	instructions: ; String of bytes, 0xFE terminated
	@0x0B00
	input:
	include Day4InputTest
	U8 3 ; ascii ETX