; SPDX-FileCopyrightText: 2026 Zeal 8-bit Computer <contact@zeal8bit.com>
;
; SPDX-License-Identifier: Apache-2.0
	ORG 0x4000
start:
	PUSH BC	; save BC for later (args length or 0)
	PUSH DE ; save DE for later (args pointer or 0)
	LD H,0	; Stdout
	LD L,1	; write syscall
	LD DE,hello_world
	LD BC,14
	RST 8

	LD A,'x' ; test character literal parsing in parse_int
	CALL put_char
	LD A,'\n'
	CALL put_char
	CALL puts ; print the message for the test
	.dm "Hello, Zeal OS!\n" ; inline string for puts
	.db 0

	POP DE	; restore DE to point to args string
	POP BC
	LD HL,1
	RST 8

	LD HL,1	; line feed
	LD DE,lf_msg
	LD BC,1
	RST 8 

	; Open output.txt for writing
	LD L,2	; open syscall
	LD BC,out_path
	LD H,0x15	; flags = 1 for write-only, 16+4 create/truncate
	RST 8

	OR A ; See if there was an error opening the file (negative in error case, so high bit set)
	JP P, write_file

	CALL puts ; print the error message for the open failure
	.dm "open call error!"
	.db 0
	POP AF ; restore to A for error code
	PUSH AF ; save error code for printing
	CALL print_error ; print error code in A as hex
	POP AF ; restore to A for exit code

	JP done

write_file:
	CALL puts ; print the message for the write test
	.dm "writing to file handle..."
	.db 0
	PUSH AF
	CALL print_hex_8 ; print file handle in A as hex for debugging
	LD A,10 ; print LF after file handle
	CALL put_char
	POP AF

	LD (file_handle), A ; save file handle for later

	LD H,A
	LD L,1	; write syscall
	LD DE,hello_world
	LD BC,14
	RST 8

	OR A ; See if there was an error writing to the file
	JP Z, close_file ; if zero, success, so skip to close_file

	CALL puts ; print the error message for the write failure
	.dm "write call error!"
	.db 0
	PUSH AF ; save error code for printing
	CALL print_error ; print error code in A as hex
	POP AF ; restore to A for exit code
	JP done

close_file:
	CALL puts
	.dm "closing file handle...\n"
	.db 0

	LD A, (file_handle)
	LD H,A
	; Close the file
	LD L,3	; close syscall
	RST 8

	OR A ; See if there was an error closing the file
	JP Z, done ; if zero, success, so skip to done

	PUSH AF ; save error code for printing
	CALL puts ; print the error message for the close failure
	.dm "close call error!"
	.db 0
	POP AF ; restore to A for error code
	PUSH AF ; save error code for printing
	CALL print_error ; print error code in A as hex
	POP AF ; restore to A for exit code
	JR done 

done:
	CALL puts
	.dm "exiting...\n"
	.db 0
	LD H,A ;status code 0 for success
	LD L,15	; exit syscall
	RST 8

	RET ; should never reach here


print_error:
	PUSH AF
	CALL print_hex_8
	LD A,10 ; print LF after error code
	CALL put_char
	POP AF
	RET

; Helper to print an 8-bit value in hex (for error codes)
; Expects the value in B, and will print two hex digits to port 0x10.
print_hex_8:
	PUSH AF
	RRCA ; move high 4 bits to low bit for printing
	RRCA
	RRCA
	RRCA
	CALL print_mask
	POP AF
	; fall through to print low bits
; Helper to print the low 4 bits of A as a hex digit, then return with A unchanged.
print_mask:
	PUSH AF
	AND 0xF
	CP 10
	JP C, print_digit
	ADD A,7 ; convert to ASCII letter for 10-15
print_digit:
	ADD A, 48 ; convert to ASCII digit
	CALL put_char ; print error code as hex digit
	POP AF ; restore A
	RET

put_char:
	PUSH AF
	PUSH BC
	PUSH DE
	PUSH HL

	LD (char_buf),A
	LD H,0
	LD L,1
	LD DE,char_buf
	LD BC,1
	RST 8

	POP HL
	POP DE
	POP BC
	POP AF
	RET

; Inline puts.  Scan for 0 and print the string until then.  
; Uses the write syscall, so it will print to stdout or a file depending 
;on how the syscalls are set up.
puts:
	EX (SP), HL ; HL = return address, but also temp for scanning string
	PUSH AF
	PUSH BC
	PUSH DE

	PUSH HL ; save beginning string address for write syscall
	LD BC,0 ; length starts at 0
find_zero:
	LD A, (HL)
	INC HL
	OR A
	JP Z, found_zero
	INC BC
	JR find_zero

found_zero:
	; BC now has the length
	POP DE	; start of inline string
	PUSH HL ; new return address
	LD H,0
	LD L,1
	RST 8

	POP HL	; new return address
	POP DE
	POP BC
	POP AF
	EX (SP), HL	; restore HL, and put the new return address back on top of the stack
	RET

char_buf:
	.db 0 

file_handle:
	.db 0xFF ; invalid file handle to start

hello_world:
	.dm "parsing args!"
lf_msg:
	.db 10
	.db 0

out_path:
	.dm "output.txt"
	.db 0
