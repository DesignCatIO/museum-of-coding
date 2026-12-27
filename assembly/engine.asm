; Four logical levels, oldest first. The fifth scratch cell lets a pending
; operand participate in a binary operation without sacrificing T on failure.
default rel
extern strtod, snprintf, feclearexcept, fetestexcept
extern pow, log, log10, exp, sin, cos, tan, asin, acos, atan, remainder
global dispatch, values, depth, pending, digits, negative, radians, fault, format_x

section .bss
values:   resq 4
work:     resq 5
depth:    resd 1
digits:   resd 1
negative: resd 1
radians:  resd 1
fault:    resq 1
pending:  resb 16               ; 15 input characters and NUL

section .rodata
align 16
abs_mask: dq 0x7fffffffffffffff,0
sign_bit: dq 0x8000000000000000,0
one:      dq 1.0
pi:       dq 3.141592653589793
half_pi:  dq 1.5707963267948966
euler:    dq 2.718281828459045
quarter:  dq 90.0
half_turn:dq 180.0
turn:     dq 360.0
to_rad:   dq 0.017453292519943295
to_deg:   dq 57.29577951308232
rad_max:  dq 1.0e8
epsilon:  dq 4.440892098500626e-16
decimal:  db '%.14g',0
err_need: db 'Need an operand',0
err_pair: db 'Need two operands',0
err_zero: db 'Division by zero',0
err_real: db 'Outside real domain',0
err_fact: db 'Factorial needs integer 0–170',0
err_tan:  db 'Undefined tangent',0
err_rad:  db 'Angle exceeds 1e8 rad',0
err_size: db 'Entry limit reached',0
err_dot:  db 'Already a decimal point',0
err_range:db 'Numeric range exceeded',0

section .text
; XMM0 = finite value, RDI = 32-byte output. Do not round the stored operand.
format_x:
    mov esi, 32
    lea rdx, [decimal]
    mov eax, 1
    jmp snprintf

; EDI = one action byte. Returns NULL or a static diagnostic.
dispatch:
    push rbx
    push r12
    push r13
    mov ebx, edi
    mov r12d, [depth]
    mov r13d, [digits]
    mov qword [fault], 0
    cmp bl, 'c'
    je .clear
    cmp bl, 'd'
    je .degree
    cmp bl, 'r'
    je .radian
    cmp bl, 8
    je .back
    cmp bl, '0'
    jb .other
    cmp bl, '9'
    jbe .append
.other:
    cmp bl, '.'
    je .dot
    cmp bl, '~'
    jne .stage
    test r13d, r13d
    jnz .toggle
    test r12d, r12d
    jnz .stage
.toggle:
    xor dword [negative], 1
    jmp .done
.clear:
    mov dword [depth], 0
.discard:
    mov dword [negative], 0
    mov dword [digits], 0
    mov byte [pending], 0
    jmp .done
.degree:
    mov dword [radians], 0
    jmp .done
.radian:
    mov dword [radians], 1
    jmp .done
.back:
    test r13d, r13d
    jz .discard
    dec r13d
    jz .discard
    mov [digits], r13d
    mov byte [pending+r13], 0
    jmp .done
.dot:
    test r13d, r13d
    jnz .check_dot
    mov byte [pending], '0'
    inc r13d
    jmp .append
.check_dot:
    lea rdi, [pending]
    mov ecx, r13d
    mov al, '.'
    repne scasb
    je .duplicate
.append:
    cmp r13d, 15
    jae .long
    mov [pending+r13], bl
    inc r13d
    mov byte [pending+r13], 0
    mov [digits], r13d
    jmp .done

.stage:
    cmp bl, 'k'                 ; DROP cancels an edit first
    jne .copy
    mov eax, [negative]
    or eax, r13d
    jnz .discard
.copy:
    lea rsi, [values]
    lea rdi, [work]
    mov ecx, 4
    rep movsq
    test r13d, r13d
    jz .evaluate
    lea rdi, [pending]          ; grammar ensured by .dot and .append
    xor esi, esi
    call strtod
    cmp dword [negative], 0
    je .push_edit
    xorpd xmm1, xmm1             ; SWAP may place this value directly in Y
    ucomisd xmm0, xmm1
    je .push_edit
    xorpd xmm0, [sign_bit]
.push_edit:
    movsd [work+r12*8], xmm0
    inc r12d
.evaluate:
    mov edi, 0x3d               ; glibc x86 FE_ALL_EXCEPT
    call feclearexcept
    cmp bl, 'p'
    je .pi
    cmp bl, 'e'
    je .euler
    test r12d, r12d
    jz .need
    movsd xmm0, [work+r12*8-8]
    cmp bl, 13
    je .enter
    cmp bl, 'k'
    je .drop
    cmp bl, '~'
    je .negate
    cmp bl, 'q'
    je .square
    cmp bl, 'v'
    je .root
    cmp bl, 'i'
    je .inverse
    cmp bl, '!'
    je .factorial
    cmp bl, 'l'
    je .ln
    cmp bl, 'g'
    je .log
    cmp bl, 'E'
    je .exp
    cmp bl, 's'
    je .trig
    cmp bl, 'o'
    je .trig
    cmp bl, 't'
    je .trig
    cmp bl, 'S'
    je .asin
    cmp bl, 'O'
    je .acos
    cmp bl, 'T'
    je .atan
    cmp r12d, 2
    jb .pair
    movapd xmm1, xmm0
    movsd xmm0, [work+r12*8-16]
    cmp bl, 'w'
    je .swap
    dec r12d
    cmp bl, '+'
    je .plus
    cmp bl, '-'
    je .minus
    cmp bl, '*'
    je .times
    cmp bl, '/'
    je .divide
    cmp bl, '^'
    jne .done
    xorpd xmm2, xmm2
    ucomisd xmm0, xmm2
    jne .power
    ucomisd xmm1, xmm2
    jbe .domain
.power:
    call pow
    jmp .result
.plus:
    addsd xmm0, xmm1
    jmp .result
.minus:
    subsd xmm0, xmm1
    jmp .result
.times:
    mulsd xmm0, xmm1
    jmp .result
.divide:
    xorpd xmm2, xmm2
    ucomisd xmm1, xmm2
    je .zero
    divsd xmm0, xmm1
    jmp .result
.swap:
    movsd [work+r12*8-16], xmm1
    jmp .result
.drop:
    dec r12d
    jmp .publish
.enter:
    test r13d, r13d
    jnz .result
    jmp .push
.pi:
    movsd xmm0, [pi]
    jmp .push
.euler:
    movsd xmm0, [euler]
.push:
    ; When a constant follows pending input at capacity, make room twice.
    cmp r12d, 5
    jb .room
    lea rsi, [work+8]
    lea rdi, [work]
    mov ecx, 4
    rep movsq
    dec r12d
.room:
    inc r12d
    jmp .result
.negate:
    xorpd xmm0, [sign_bit]
    jmp .result
.square:
    mulsd xmm0, xmm0
    jmp .result
.root:
    sqrtsd xmm0, xmm0
    jmp .result
.inverse:
    movapd xmm1, xmm0
    movsd xmm0, [one]
    jmp .divide
.factorial:
    cvttsd2si eax, xmm0
    cmp eax, 170
    ja .bad_fact
    cvtsi2sd xmm1, eax
    ucomisd xmm1, xmm0
    jne .bad_fact
    movsd xmm0, [one]
    test eax, eax
    jz .result
.multiply:
    mulsd xmm0, xmm1
    subsd xmm1, [one]
    dec eax
    jnz .multiply
    jmp .result
.ln:
    xorpd xmm1, xmm1
    ucomisd xmm0, xmm1
    jbe .domain
    call log
    jmp .result
.log:
    xorpd xmm1, xmm1
    ucomisd xmm0, xmm1
    jbe .domain
    call log10
    jmp .result
.exp:
    call exp
    jmp .result
.trig:
    cmp dword [radians], 0
    jne .rad_trig
    movsd xmm1, [turn]
    call remainder
    ; Cardinal degrees are exactly representable. Handle their zeros here
    ; so the small error in the approximation of pi is not magnified.
    movapd xmm1, xmm0
    andpd xmm1, [abs_mask]
    ucomisd xmm1, [quarter]
    jne .half_turn
    cmp bl, 't'
    je .pole
    cmp bl, 'o'
    je .exact_zero
    jmp .convert
.half_turn:
    ucomisd xmm1, [half_turn]
    jne .convert
    cmp bl, 'o'
    je .convert
.exact_zero:
    xorpd xmm0, xmm0
    jmp .result
.convert:
    mulsd xmm0, [to_rad]
    jmp .forward
.rad_trig:
    movapd xmm2, xmm0
    andpd xmm2, [abs_mask]
    ucomisd xmm2, [rad_max]
    ja .big_angle
    cmp bl, 't'
    jne .forward
    movsd xmm1, [pi]
    call remainder
    andpd xmm0, [abs_mask]
    subsd xmm0, [half_pi]
    andpd xmm0, [abs_mask]
    movsd xmm1, [work+r12*8-8]
    andpd xmm1, [abs_mask]
    mulsd xmm1, [epsilon]
    ucomisd xmm0, xmm1
    jbe .pole
    movsd xmm0, [work+r12*8-8]
.forward:
    cmp bl, 's'
    je .sin
    cmp bl, 'o'
    je .cos
    call tan
    jmp .result
.sin:
    call sin
    jmp .result
.cos:
    call cos
    jmp .result
.asin:
    call asin
    jmp .output_angle
.acos:
    call acos
    jmp .output_angle
.atan:
    call atan
.output_angle:
    cmp dword [radians], 0
    jne .result
    mulsd xmm0, [to_deg]

.result:
    ; Also catch invalid powers and underflow to an apparently valid zero.
    movq rax, xmm0
    btr rax, 63
    test rax, rax
    jnz .store
    xorpd xmm0, xmm0
.store:
    movsd [work+r12*8-8], xmm0
    mov edi, 0x1d
    call fetestexcept
    test eax, 1
    jnz .domain
    test eax, eax
    jnz .range
    mov rax, [work+r12*8-8]
    shr rax, 52
    and eax, 0x7ff
    cmp eax, 0x7ff
    je .range
.publish:
    lea rsi, [work]
    cmp r12d, 4
    jbe .fits
    add rsi, 8
    dec r12d
.fits:
    lea rdi, [values]
    mov ecx, r12d
    rep movsq
    mov [depth], r12d
    jmp .discard

%macro error 2
.%1:
    lea rax, [%2]
    mov [fault], rax
    jmp .done
%endmacro
    error need, err_need
    error pair, err_pair
    error zero, err_zero
    error domain, err_real
    error bad_fact, err_fact
    error pole, err_tan
    error big_angle, err_rad
    error duplicate, err_dot
    error long, err_size
    error range, err_range
.done:
    mov rax, [fault]
    pop r13
    pop r12
    pop rbx
    ret
