; XFillRectangle with a foreground pixel. Four stacked arguments survive
; XSetForeground before the last on-stack parameter is forwarded to Xlib.
rectangle:
    push rcx
    push rdx
    push rsi
    push rdi
    sub rsp, 8
    mov rdi, [display]
    mov rsi, [gc]
    mov edx, r8d
    call XSetForeground
    add rsp, 8
    pop rcx
    pop r8
    pop r9
    mov rdi, [display]
    mov rsi, [pixmap]
    mov rdx, [gc]
    call XFillRectangle
    add rsp, 8
    ret

%macro rect 5
    mov edi, %1
    mov esi, %2
    mov edx, %3
    mov ecx, %4
    mov r8d, %5
    call rectangle
%endmacro

; RDI UTF-8, ESI font, EDX anchor, ECX vertical center, R8 alignment,
; R9 XftColor. XGlyphInfo.xOff is the real advance, including spaces.
lettering:
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32
    mov rbx, rdi
    mov r12, [fonts+rsi]
    mov r13d, edx
    mov r14d, ecx
    mov r15, r9
    mov [rsp+8], r8d
    call strlen
    mov [rsp], rax
    mov rdi, [display]
    mov rsi, r12
    mov rdx, rbx
    mov ecx, eax
    lea r8, [rsp+16]
    call XftTextExtentsUtf8
    movsx eax, word [rsp+24]
    cmp dword [rsp+8], LEFT
    je .baseline
    cmp dword [rsp+8], RIGHT
    je .offset
    sar eax, 1
.offset:
    sub r13d, eax
.baseline:
    mov eax, [r12]
    sub eax, [r12+4]
    sar eax, 1
    mov rdi, [draw]
    mov rsi, r15
    mov rdx, r12
    mov ecx, r13d
    lea r8d, [r14+rax]
    mov r9, rbx
    call XftDrawStringUtf8
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

%macro label 6
    mov rdi, %1
    mov esi, %2
    mov edx, %3
    mov ecx, %4
    mov r8d, %5
    mov r9, %6
    call lettering
%endmacro

render:
    push rbx
    push r12
    push r13
    push r14
    push r15
    rect 0,0,W,H,PAPER
    ; Four stacked traces, bottom trace set wide like the active register.
    rect 24,24,21,4,INK
    rect 24,31,21,4,INK
    rect 24,38,21,4,INK
    rect 24,45,29,7,INK
    label heading,HEAD,66,38,LEFT,black
    label system,SMALL,380,38,RIGHT,muted
    rect 24,74,520,108,LINE
    rect 24,182,520,68,INK
    cmp dword [focus], 0
    je .unfocused
    rect 24,272,8,8,INK
    jmp .status
.unfocused:
    rect 24,272,8,8,LINE
    rect 26,274,4,4,PAPER
.status:
    mov eax, [digits]
    or eax, [negative]
    setnz al
    movzx eax, al
    mov [typing], eax
    mov r12, ready
    test eax, eax
    jz .check_focus
    mov r12, editing
.check_focus:
    cmp dword [focus], 0
    jne .check_fault
    mov r12, inactive
.check_fault:
    cmp qword [fault], 0
    je .normal
    mov r12, [fault]
    rect 40,261,302,30,INK
    label r12,SMALL,49,276,LEFT,white
    jmp .count
.normal:
    label r12,SMALL,44,276,LEFT,muted
.count:
    lea rdi, [stack_text]
    mov esi, 32
    lea rdx, [stack_fmt]
    mov ecx, [depth]
    xor eax, eax
    call snprintf
    label stack_text,SMALL,544,276,RIGHT,muted

    ; Render the virtual stack, with pending input in X. The depth readout
    ; counts committed values only, even when T is temporarily obscured.
    xor ebx, ebx
    mov r13d, 92
.upper:
    lea r14d, [r13-17]
    rect 25,r14d,518,35,WHITE
    label [labels+rbx*8],SMALL,49,r13d,CENTER,muted
    mov eax, [depth]
    add eax, [typing]
    lea eax, [rax+rbx-4]
    mov r14, dash
    test eax, eax
    js .upper_text
    movsd xmm0, [values+rax*8]
    lea rdi, [buffer]
    call format_x
    mov r14, buffer
.upper_text:
    label r14,NUMBER,522,r13d,RIGHT,black
    add r13d, 36
    inc ebx
    cmp ebx, 3
    jb .upper
    label label_x,FN,49,216,CENTER,white
    mov r14, empty
    cmp dword [typing], 0
    je .committed
    rect 527,198,3,36,WHITE
    lea rdi, [buffer]
    mov esi, 32
    lea rdx, [edit_fmt]
    lea rcx, [none]
    cmp dword [negative], 0
    je .unsigned
    lea rcx, [dash]
.unsigned:
    lea r8, [pending]
    xor eax, eax
    call snprintf
    jmp .formatted
.committed:
    mov eax, [depth]
    test eax, eax
    jz .active
    movsd xmm0, [values+rax*8-8]
    lea rdi, [buffer]
    call format_x
.formatted:
    mov r14, buffer
.active:
    label r14,ACTIVE,522,216,RIGHT,white
    lea rdi, [title]
    mov esi, 160
    lea rdx, [title_fmt]
    lea rcx, [keys+28]
    cmp dword [radians], 0
    je .name
    add rcx, STRIDE
.name:
    mov r8, r14
    mov r9, r12
    xor eax, eax
    call snprintf
    window_args
    lea rdx, [title]
    call XStoreName

    lea rbx, [keys]
.button:
    mov r12d, [rbx+24]
    mov eax, [rbx+16]
    cmp eax, [pressed]
    jne .mode
    mov r12d, 0x585858
    jmp .frame
.mode:
    mov ecx, [radians]
    imul ecx, STRIDE
    add ecx, keys
    cmp ebx, ecx
    jne .frame
    mov r12d, INK
.frame:
    rect [rbx],[rbx+4],[rbx+8],[rbx+12],LINE
    mov edi, [rbx]
    inc edi
    mov esi, [rbx+4]
    inc esi
    mov edx, [rbx+8]
    sub edx, 2
    mov ecx, [rbx+12]
    sub ecx, 2
    mov r8d, r12d
    call rectangle
    lea rdi, [rbx+28]
    mov esi, [rbx+20]
    mov edx, [rbx+8]
    shr edx, 1
    add edx, [rbx]
    mov ecx, [rbx+12]
    shr ecx, 1
    add ecx, [rbx+4]
    mov r8d, CENTER
    mov r9, black
    cmp r12d, 0x585858
    ja .legend
    mov r9, white
.legend:
    call lettering
    add rbx, STRIDE
    cmp rbx, end_keys
    jb .button

    mov rdi, [display]
    mov rsi, [pixmap]
    mov rdx, [win]
    mov rcx, [gc]
    xor r8d, r8d
    xor r9d, r9d
    push 0
    push 0
    push H
    push W
    call XCopyArea
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
