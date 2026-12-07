.text
.globl main
main:
        # 1. addu, cap 1: 0x7FFFFFFF + 0x00000001 -> $t2 = 0x80000000 (khong loi)
        li    $t0, 0x7FFFFFFF
        li    $t1, 0x00000001
        addu  $t2, $t0, $t1

        # 2. addu, cap 2: 0xFFFFFFFF + 0x00000001 -> $t2 = 0x00000000 (khong loi)
        li    $t0, 0xFFFFFFFF
        li    $t1, 0x00000001
        addu  $t2, $t0, $t1

        # 3. add, cap 2: 0xFFFFFFFF + 0x00000001 -> $t2 = 0x00000000 (khong loi)
        li    $t0, 0xFFFFFFFF
        li    $t1, 0x00000001
        add   $t2, $t0, $t1

        # 4. add, cap 1: 0x7FFFFFFF + 0x00000001 -> bao loi arithmetic overflow
        li    $t0, 0x7FFFFFFF
        li    $t1, 0x00000001
        add   $t2, $t0, $t1

        li    $v0, 10
        syscall