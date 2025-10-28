section .text

global halt
halt:
    hlt
    jmp halt