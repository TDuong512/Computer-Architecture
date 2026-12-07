.data
pairs:  .word 0xFFFFFFFF, 0xFFFFFFFF
        .word 0x80000000, 0x80000000
        .word 0x7FFFFFFF, 0x80000000
        .word 25521759,   25521759 # N x N
        .word -25521759,  25521759 # (-N) x N

.text
.globl main
main:
        la    $s0, pairs
        li    $s1, 0
        li    $s2, 5

loop_tn2:
        beq   $s1, $s2, end_tn2
        lw    $s3, 0($s0) # A
        lw    $s4, 4($s0) # B

        # 1. multu_sw
        move  $a0, $s3
        move  $a1, $s4
        jal   multu_sw
        move  $a0, $v1 # nua cao
        move  $a1, $v0 # nua thap
        jal   print_pair

        # 2. multu (phan cung)
        multu $s3, $s4
        mfhi  $a0
        mflo  $a1
        jal   print_pair

        # 3. mult_sw
        move  $a0, $s3
        move  $a1, $s4
        jal   mult_sw
        move  $a0, $v1 # nua cao
        move  $a1, $v0 # nua thap
        jal   print_pair

        # 4. mult (phan cung)
        mult  $s3, $s4
        mfhi  $a0
        mflo  $a1
        jal   print_pair

        addiu $s0, $s0, 8
        addiu $s1, $s1, 1
        j     loop_tn2

end_tn2:
        li    $v0, 10
        syscall

# multu_sw: nhan khong dau 32x32 -> 64 bit ($a0=A, $a1=B -> $v0=thap, $v1=cao)
multu_sw:
        li    $v0, 0 # tich thap = 0
        li    $v1, 0 # tich cao = 0
        move  $t0, $a0 # so bi nhan thap = A
        li    $t1, 0 # so bi nhan cao = 0
        move  $t2, $a1 # so nhan = B
        li    $t3, 32 # dem 32 vong
multu_loop:
        beq   $t3, $zero, multu_done
        andi  $t4, $t2, 1 # kiem tra bit 0 cua so nhan
        beq   $t4, $zero, multu_shift
        addu  $v0, $v0, $t0 # cong nua thap
        sltu  $t4, $v0, $t0 # co nho C tu nua thap
        addu  $v1, $v1, $t1 # cong nua cao
        addu  $v1, $v1, $t4 # cong them bit nho C
multu_shift:
        srl   $t4, $t0, 31 # bit 31 cua so bi nhan thap
        sll   $t1, $t1, 1 # dich trai nua cao
        or    $t1, $t1, $t4 # chuyen bit 31 sang bit 0 nua cao
        sll   $t0, $t0, 1 # dich trai nua thap
        srl   $t2, $t2, 1 # dich phai so nhan
        addiu $t3, $t3, -1
        j     multu_loop
multu_done:
        jr    $ra

# mult_sw: nhan co dau 32x32 -> 64 bit ($a0, $a1 -> $v0=thap, $v1=cao)
mult_sw:
        addiu $sp, $sp, -8
        sw    $ra, 4($sp)
        sw    $s0, 0($sp)

        xor   $s0, $a0, $a1 # bit 31 cua $s0 = dau cua tich

        bgez  $a0, abs_b # lay tri tuyet doi A bang subu
        subu  $a0, $zero, $a0
abs_b:
        bgez  $a1, do_mult # lay tri tuyet doi B bang subu
        subu  $a1, $zero, $a1
do_mult:
        jal   multu_sw # nhan hai tri tuyet doi

	bgez  $s0, mult_sw_end # neu A, B cung dau thi giu nguyen
        nor   $v0, $v0, $zero # bu 2 so 64 bit: dao bit ca 2 nua
        nor   $v1, $v1, $zero
        addiu $v0, $v0, 1 # cong 1 vao nua thap
        sltiu $t0, $v0, 1 # co nho neu $v0 tran ve 0 (sua sltu -> sltiu)
        addu  $v1, $v1, $t0 # cong nho vao nua cao
mult_sw_end:
        lw    $s0, 0($sp)
        lw    $ra, 4($sp)
        addiu $sp, $sp, 8
        jr    $ra

# print_pair (cap san): in $a0 va $a1 dang hex
print_pair:
        move  $t9, $a1
        li    $v0, 34
        syscall
        li    $a0, 32
        li    $v0, 11
        syscall
        move  $a0, $t9
        li    $v0, 34
        syscall
        li    $a0, 10
        li    $v0, 11
        syscall
        jr    $ra