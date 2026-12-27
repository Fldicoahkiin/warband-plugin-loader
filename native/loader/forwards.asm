; 每个导出一个跳板，跳到系统 winhttp.dll 里的同名函数。表由 main.cpp 在载入时填好。
INCLUDE forwards.inc
IFDEF RAX
EXTERN forward_table:QWORD
.code
forward MACRO index
forward_&index& PROC
    jmp QWORD PTR [forward_table + index * 8]
forward_&index& ENDP
ENDM
ELSE
.686
.model flat, c
EXTERN forward_table:DWORD
.code
forward MACRO index
forward_&index& PROC
    jmp DWORD PTR [forward_table + index * 4]
forward_&index& ENDP
ENDM
ENDIF
index = 0
REPT FORWARD_COUNT
    forward %index
    index = index + 1
ENDM
END
