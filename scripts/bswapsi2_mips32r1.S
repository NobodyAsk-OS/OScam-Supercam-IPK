    .text
    .set nomips16
    .set noreorder
    .globl __bswapsi2
    .type __bswapsi2, @function
__bswapsi2:
    srl  $t0, $a0, 24
    srl  $t1, $a0, 8
    andi $t1, $t1, 0xff00
    or   $v0, $t0, $t1
    andi $t2, $a0, 0xff00
    sll  $t2, $t2, 8
    or   $v0, $v0, $t2
    sll  $t3, $a0, 24
    jr   $ra
    or   $v0, $v0, $t3
    .size __bswapsi2, .-__bswapsi2
