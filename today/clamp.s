    .syntax unified
    .thumb
    .globl clamp
    .thumb_func
clamp:
    cmp   r0, r1
    it    gt
    movgt r0, r1
    rsbs  r1, r1, #0
    cmp   r0, r1
    it    lt
    movlt r0, r1
    bx    lr
