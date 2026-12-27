; Link with the production dispatch and formatter. Each record gives the
; action stream, final depth, edit length, fault flag, X, and optional Y.
default rel
extern dispatch, values, depth, pending, digits, fault, format_x
extern puts, printf, strcmp
global self_test

section .rodata
align 16
abs_mask: dq 0x7fffffffffffffff,0
epsilon:  dq 1.0e-12
one:      dq 1.0
failure:  db 'Failed assembly test #%d',10,0
success:  db 'Register and calculation tests passed',0
rounded:  db '3.1415926535898',0
%macro check 5-6 0.0
    dd %2, %3, %4, 0
    dq %5, %6
    db %1, 0
%endmacro
cases:
    check `2\r3\r4*+`, 1,0,0, 14.0
    check `7\r2-`, 1,0,0, 5.0
    check `2\r3^`, 1,0,0, 8.0
    check `8\r2w/`, 1,0,0, 0.25
    check `8\r2/`, 1,0,0, 4.0
    check `8\r2w-`, 1,0,0, -6.0
    check '30s', 1,0,0, 0.5
    check 'rpo', 1,0,0, -1.0
    check '.5S', 1,0,0, 30.0
    check 'r1S', 1,0,0, 1.5707963267948966
    check '0O', 1,0,0, 90.0
    check '1T', 1,0,0, 45.0
    check '45t', 1,0,0, 1.0
    check '90o', 1,0,0, 0.0
    check '180s', 1,0,0, 0.0
    check '540~t', 1,0,0, 0.0
    check `1\r0~w`, 2,0,0, 1.0,0.0
    check '1000g', 1,0,0, 3.0
    check 'el', 1,0,0, 1.0
    check '1E', 1,0,0, 2.718281828459045
    check '0!', 1,0,0, 1.0
    check '5!', 1,0,0, 120.0
    check '170!', 1,0,0, 7.257415615307999e306
    check '171!', 0,3,1, 0.0
    check '2~!', 0,1,1, 0.0
    check '2.3!', 0,3,1, 0.0
    check '2vqi', 1,0,0, 0.5
    check '270~t', 0,3,1, 0.0
    check 'rp2/t', 1,0,1, 1.5707963267948966
    check '90t8', 0,3,0, 0.0
    check '5+', 0,1,1, 0.0
    check `5\r+`, 1,0,1, 5.0
    check `5\r0/`, 1,1,1, 5.0
    check `5\r0\r/`, 2,0,1, 0.0,5.0
    check `5\r0/\b2/`, 1,0,0, 2.5
    check `6\r4~\rv`, 2,0,1, -4.0,6.0
    check `6\r4~\rv~v+`, 1,0,0, 8.0
    check '2S', 0,1,1, 0.0
    check '0l', 0,1,1, 0.0
    check '0i', 0,1,1, 0.0
    check `2~\r.5^`, 1,3,1, -2.0
    check `10\r400\r^`, 2,0,1, 400.0,10.0
    check `10\r400\r^k2^`, 1,0,0, 100.0
    check '999E', 0,3,1, 0.0
    check '999~E', 0,3,1, 0.0
    check `1234567890123456`, 0,15,1, 0.0
    check `1234567890123456\b0~\r`, 1,0,0, -123456789012340.0
    check '12..', 0,3,1, 0.0
    check `2\r\r`, 2,0,0, 2.0,2.0
    check `1\r2\r3\r4\r5\rkk`, 2,0,0, 3.0,2.0
    check `1\r2\r3\r4\r0/kkkk`, 1,0,0, 1.0
    check `1\r2\r3\r4\r2*kkk`, 1,0,0, 1.0
    check `1\r2\r3\r4\r5p`, 4,0,0, 3.141592653589793,5.0
    check `5\r3c`, 0,0,0, 0.0
    check 'p', 1,0,0, 3.141592653589793
end_cases:

section .text
self_test:
    push rbx
    push r12
    push r13
    sub rsp, 32
    lea rbx, [cases]
    xor r13d, r13d
.case:
    inc r13d
    mov edi, 'c'
    call dispatch
    mov edi, 'd'
    call dispatch
    lea r12, [rbx+32]
.key:
    movzx edi, byte [r12]
    inc r12
    test edi, edi
    jz .assert
    call dispatch
    jmp .key
.assert:
    mov eax, [depth]
    cmp eax, [rbx]
    jne .failed
    mov edx, [digits]
    cmp edx, [rbx+4]
    jne .failed
    cmp byte [pending+rdx], 0
    jne .failed
    xor edx, edx
    cmp qword [fault], 0
    setne dl
    cmp edx, [rbx+8]
    jne .failed
    xor ecx, ecx
.value:
    test eax, eax
    jz .next
    dec eax
    movsd xmm0, [values+rax*8]
    movsd xmm1, [rbx+16+rcx*8]
    cmp qword [rbx+16+rcx*8], 0
    jne .approx
    cmp qword [values+rax*8], 0 ; Exact positive zero, including the sign bit.
    jne .failed
.approx:
    subsd xmm0, xmm1
    andpd xmm0, [abs_mask]
    andpd xmm1, [abs_mask]
    maxsd xmm1, [one]
    mulsd xmm1, [epsilon]
    ucomisd xmm0, xmm1
    jp .failed
    ja .failed
    inc ecx
    cmp ecx, 2
    jb .value
.next:
    mov rbx, r12
    cmp rbx, end_cases
    jb .case
    movsd xmm0, [values]
    mov rdi, rsp
    call format_x
    mov rdi, rsp
    lea rsi, [rounded]
    call strcmp
    test eax, eax
    jnz .failed
    lea rdi, [success]
    call puts
    xor eax, eax
    jmp .done
.failed:
    lea rdi, [failure]
    mov esi, r13d
    xor eax, eax
    call printf
    mov eax, 1
.done:
    add rsp, 32
    pop r13
    pop r12
    pop rbx
    ret

%ifdef STANDALONE
global main
main:
    jmp self_test
%endif
