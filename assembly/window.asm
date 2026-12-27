; Register 04, one Xlib window and a pixmap back buffer.
default rel
global main
extern dispatch, format_x, values, depth, digits, negative, pending, radians, fault, self_test
extern strcmp, strlen, snprintf, puts
extern XOpenDisplay, XCloseDisplay, XDefaultScreen, XRootWindow, XDefaultVisual
extern XDefaultColormap, XDefaultDepth, XCreateSimpleWindow, XSelectInput, XStoreName
extern XInternAtom, XSetWMProtocols, XSetWMNormalHints, XMapWindow, XNextEvent
extern XCreateGC, XSetGraphicsExposures, XCreatePixmap, XCopyArea, XFillRectangle
extern XSetForeground, XLookupString, XFreeGC, XFreePixmap, XDestroyWindow
extern XSetErrorHandler
extern XftFontOpenName, XftDrawCreate, XftDrawDestroy, XftFontClose
extern XftDrawStringUtf8, XftTextExtentsUtf8

%define W 568
%define H 742
%define INK 0x181818
%define PAPER 0xf3f3f3
%define LINE 0xbebebe
%define WHITE 0xffffff
%define MID 0xdcdcdc
%define PALE 0xe9e9e9
%define SMALL 0
%define FN 8
%define DIGIT 16
%define NUMBER 24
%define ACTIVE 32
%define HEAD 40
%define LEFT 0
%define CENTER 1
%define RIGHT 2

section .rodata
test_arg: db '--self-test',0
open_fail: db 'Cannot open the X11 display',0
setup_fail: db 'Need a 24-bit X11 display and DejaVu fonts',0
delete_str: db 'WM_DELETE_WINDOW',0
protocol_str: db 'WM_PROTOCOLS',0
heading: db 'Register 04',0
system: db 'RPN',0
title_fmt: db 'Register 04  |  %s  |  X = %s  |  %s',0
label_t: db 'T',0
label_z: db 'Z',0
label_y: db 'Y',0
label_x: db 'X',0
labels: dq label_t,label_z,label_y,label_x
dash: db '-',0
empty: db '0',0
ready: db 'Ready',0
editing: db 'Entry',0
inactive: db 'Inactive',0
stack_fmt: db 'STACK  %d / 4',0
edit_fmt: db '%s%s',0
none: db 0
face0: db 'DejaVu Sans Mono:bold:pixelsize=14',0
face1: db 'DejaVu Sans:pixelsize=18',0
face2: db 'DejaVu Sans:bold:pixelsize=23',0
face3: db 'DejaVu Sans Mono:pixelsize=20',0
face4: db 'DejaVu Sans Mono:bold:pixelsize=32',0
face5: db 'DejaVu Sans:bold:pixelsize=25',0
faces: dq face0,face1,face2,face3,face4,face5
; XftColor { unsigned long pixel, XRenderColor color }
%macro gray 2
%1: dq %2*0x10101
    dw %2*257,%2*257,%2*257,65535
%endmacro
gray black, 24
gray white, 255
gray muted, 86

; All hit tests and key legends use this same rectangular geometry.
; x, y, w, h, operation, font offset, fill, label[16], padding
%define STRIDE 48
%macro key 8
    dd %1,%2,%3,%4,%5,%6,%7
    %%start: db %8,0
    times 20-($-%%start) db 0
%endmacro
%macro fn 4
    key 24+88*%1,306+54*%2,80,46,%3,FN,PALE,%4
%endmacro
%macro num 4
    key 24+88*%1,478+62*%2,80,54,%3,DIGIT,WHITE,%4
%endmacro
keys:
    key 404,21,70,34,'d',SMALL,WHITE,'DEG'
    key 474,21,70,34,'r',SMALL,WHITE,'RAD'
    fn 0,0,'s','sin'
    fn 1,0,'o','cos'
    fn 2,0,'t','tan'
    fn 3,0,'l','ln'
    fn 4,0,'g','log₁₀'
    fn 5,0,'E','eˣ'
    fn 0,1,'S','asin'
    fn 1,1,'O','acos'
    fn 2,1,'T','atan'
    fn 3,1,'q','x²'
    fn 4,1,'v','√x'
    fn 5,1,'^','yˣ'
    fn 0,2,'p','π'
    fn 1,2,'e','e'
    fn 2,2,'!','x!'
    fn 3,2,'i','1/x'
    key 376,414,80,46,'w',SMALL,MID,'SWAP'
    key 464,414,80,46,'k',SMALL,MID,'DROP'
    num 0,0,'7','7'
    num 1,0,'8','8'
    num 2,0,'9','9'
    num 0,1,'4','4'
    num 1,1,'5','5'
    num 2,1,'6','6'
    num 0,2,'1','1'
    num 1,2,'2','2'
    num 2,2,'3','3'
    num 0,3,'~','±'
    num 1,3,'0','0'
    num 2,3,'.','.'
    key 288,478,80,54,'/',DIGIT,MID,'÷'
    key 288,540,80,54,'*',DIGIT,MID,'×'
    key 288,602,80,54,'-',DIGIT,MID,'−'
    key 288,664,80,54,'+',DIGIT,MID,'+'
    key 376,478,168,54,'c',SMALL,WHITE,'CLEAR'
    key 376,540,168,54,8,SMALL,WHITE,'←  BACK'
    key 376,602,168,116,13,FN,INK,'ENTER  ↵'
end_keys:

section .bss
display: resq 1
win: resq 1
gc: resq 1
pixmap: resq 1
draw: resq 1
fonts: resq 6
wm_delete: resq 1
wm_protocols: resq 1
previous_error: resq 1
event: resq 24
hints: resq 10
sym: resq 1
keystr: resb 16
title: resb 160
buffer: resb 32
stack_text: resb 32
focus: resd 1
pressed: resd 1
typing: resd 1
screen: resd 1

section .text
%macro window_args 0
    mov rdi, [display]
    mov rsi, [win]
%endmacro

main:
    push rbx
    push r12
    push r13
    cmp edi, 2
    jne .open
    mov rdi, [rsi+8]
    lea rsi, [test_arg]
    call strcmp
    test eax, eax
    jnz .open
    call self_test
    jmp .return
.open:
    xor edi, edi
    call XOpenDisplay
    test rax, rax
    jz .no_display
    mov [display], rax
    mov rdi, rax
    call XDefaultScreen
    mov [screen], eax
    mov esi, eax
    mov rdi, [display]
    call XDefaultDepth
    cmp eax, 24
    jne .bad_setup
    mov rdi, [display]
    mov esi, [screen]
    call XRootWindow
    mov rsi, rax
    mov rdi, [display]
    xor edx, edx
    xor ecx, ecx
    mov r8d, W
    mov r9d, H
    push 0
    push PAPER
    push INK
    push 0
    call XCreateSimpleWindow
    add rsp, 32
    mov [win], rax
    lea rdi, [window_error]
    call XSetErrorHandler
    mov [previous_error], rax

    ; LP64 XSizeHints with PMinSize and PMaxSize.
    mov qword [hints], 48
    mov dword [hints+24], W
    mov dword [hints+28], H
    mov dword [hints+32], W
    mov dword [hints+36], H
    window_args
    lea rdx, [hints]
    call XSetWMNormalHints
    window_args
    mov edx, (1<<21)|(1<<17)|(1<<15)|15 ; focus, structure, expose, key/button
    call XSelectInput
    mov rdi, [display]
    lea rsi, [protocol_str]
    xor edx, edx
    call XInternAtom
    mov [wm_protocols], rax
    mov rdi, [display]
    lea rsi, [delete_str]
    xor edx, edx
    call XInternAtom
    mov [wm_delete], rax
    window_args
    lea rdx, [wm_delete]
    mov ecx, 1
    call XSetWMProtocols
    window_args
    xor edx, edx
    xor ecx, ecx
    call XCreateGC
    mov [gc], rax
    mov rdi, [display]
    mov rsi, rax
    xor edx, edx
    call XSetGraphicsExposures
    window_args
    mov edx, W
    mov ecx, H
    mov r8d, 24
    call XCreatePixmap
    mov [pixmap], rax
    mov rdi, [display]
    mov esi, [screen]
    call XDefaultVisual
    mov r12, rax
    mov rdi, [display]
    mov esi, [screen]
    call XDefaultColormap
    mov rcx, rax
    mov rdx, r12
    mov rdi, [display]
    mov rsi, [pixmap]
    call XftDrawCreate
    test rax, rax
    jz .bad_setup
    mov [draw], rax
    xor ebx, ebx
.load:
    mov rdi, [display]
    mov esi, [screen]
    mov rdx, [faces+rbx]
    call XftFontOpenName
    test rax, rax
    jz .bad_setup
    mov [fonts+rbx], rax
    add ebx, 8
    cmp ebx, 48
    jb .load
    window_args
    call XMapWindow

.redraw:
    call render
.loop:
    mov rdi, [display]
    lea rsi, [event]
    call XNextEvent
    mov eax, [event]
    cmp eax, 12                 ; Expose
    je .redraw
    cmp eax, 22                 ; ConfigureNotify
    je .redraw
    cmp eax, 9
    je .focus
    cmp eax, 10
    je .blur
    cmp eax, 2
    je .keypress
    cmp eax, 3
    je .release
    cmp eax, 4
    je .click
    cmp eax, 5
    je .release
    cmp eax, 17                 ; DestroyNotify
    je .cleanup
    cmp eax, 33                 ; ClientMessage
    jne .loop
    mov rax, [wm_protocols]
    cmp [event+40], rax
    jne .loop
    mov rax, [wm_delete]
    cmp [event+56], rax
    jne .loop
    jmp .close
.focus:
    mov dword [focus], 1
    jmp .redraw
.blur:
    mov dword [focus], 0
.release:
    mov dword [pressed], 0
    jmp .redraw
.click:
    cmp dword [event+84], 1
    jne .loop
    lea rbx, [keys]
.find:
    mov eax, [event+64]
    sub eax, [rbx]
    cmp eax, [rbx+8]
    jae .next
    mov eax, [event+68]
    sub eax, [rbx+4]
    cmp eax, [rbx+12]
    jae .next
    mov edi, [rbx+16]
    jmp .act
.next:
    add rbx, STRIDE
    cmp rbx, end_keys
    jb .find
    jmp .loop
.keypress:
    lea rdi, [event]
    lea rsi, [keystr]
    mov edx, 16
    lea rcx, [sym]
    xor r8d, r8d
    call XLookupString
    cmp eax, 1
    jne .loop
    movzx edi, byte [keystr]
    cmp edi, 17                 ; Ctrl+Q
    je .close
    cmp edi, 27
    je .clear
    cmp edi, 127
    je .delete
    cmp edi, 'n'
    je .sign
    ; Only accept bytes represented by real controls.
    lea rbx, [keys]
.match:
    cmp edi, [rbx+16]
    je .act
    add rbx, STRIDE
    cmp rbx, end_keys
    jb .match
    jmp .loop
.clear:
    mov edi, 'c'
    jmp .act
.delete:
    mov edi, 8
    jmp .act
.sign:
    mov edi, '~'
.act:
    mov [pressed], edi
    call dispatch
    jmp .redraw
.close:
    window_args
    call XDestroyWindow
.cleanup:
    xor ebx, ebx
.free:
    mov rdi, [display]
    mov rsi, [fonts+rbx]
    call XftFontClose
    add ebx, 8
    cmp ebx, 48
    jb .free
    mov rdi, [draw]
    call XftDrawDestroy
    mov rdi, [display]
    mov rsi, [pixmap]
    call XFreePixmap
    mov rdi, [display]
    mov rsi, [gc]
    call XFreeGC
    mov rdi, [display]
    call XCloseDisplay
    xor eax, eax
    jmp .return
.bad_setup:
    mov rdi, [display]
    call XCloseDisplay
    lea rdi, [setup_fail]
    jmp .fail
.no_display:
    lea rdi, [open_fail]
.fail:
    call puts
    mov eax, 1
.return:
    pop r13
    pop r12
    pop rbx
    ret

; A direct XDestroyWindow from another client queues FocusOut before
; DestroyNotify. XStoreName or XCopyArea can race this final redraw.
window_error:
    mov rax, [rsi+16]           ; XErrorEvent.resourceid
    cmp rax, [win]
    jne .forward
    cmp byte [rsi+32], 3        ; BadWindow
    je .gone
    cmp byte [rsi+32], 9        ; BadDrawable
    jne .forward
.gone:
    xor eax, eax
    ret
.forward:
    jmp [previous_error]

%include "draw.inc"
