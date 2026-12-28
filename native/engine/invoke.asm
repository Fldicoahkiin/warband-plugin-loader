; 按 Windows x64 的约定调用任意函数。前四个参数同时放进整数和浮点寄存器，被调用的函数按自己的类型取用。
; uint64 engine_invoke(void* function, const uint64* arguments, int count, double* float_result)
.code
engine_invoke PROC FRAME
    push rbp
    .pushreg rbp
    push rsi
    .pushreg rsi
    push rdi
    .pushreg rdi
    push rbx
    .pushreg rbx
    sub rsp, 8
    .allocstack 8
    mov rbp, rsp
    .setframe rbp, 0
    .endprolog
    mov r11, rcx
    mov rsi, rdx
    mov ebx, r8d
    mov rdi, r9
    mov ecx, ebx
    cmp ecx, 4
    jae enough
    mov ecx, 4
enough:
    inc ecx
    and ecx, -2
    shl rcx, 3
    sub rsp, rcx
    xor ecx, ecx
copy:
    cmp ecx, ebx
    jge copied
    mov rax, [rsi + rcx * 8]
    mov [rsp + rcx * 8], rax
    inc ecx
    jmp copy
copied:
    mov rcx, [rsp]
    mov rdx, [rsp + 8]
    mov r8, [rsp + 16]
    mov r9, [rsp + 24]
    movq xmm0, rcx
    movq xmm1, rdx
    movq xmm2, r8
    movq xmm3, r9
    call r11
    movq rcx, xmm0
    mov [rdi], rcx
    lea rsp, [rbp + 8]
    pop rbx
    pop rdi
    pop rsi
    pop rbp
    ret
engine_invoke ENDP
END
