.data
pairs:    .word 7, 2
          .word -7, 2
          .word 7, -2
          .word -7, -2
          .word 0x80000000, -1 # -2147483648 : -1
buf:      .space 16
sep_msg:  .asciiz ", "
hw_msg:   .asciiz " | MARS div: "
itoa_msg: .asciiz "itoa(0x80000000) = "

.text
.globl main
main:
        la    $s0, pairs
        li    $s1, 0
        li    $s2, 5
loop_mr:
        beq   $s1, $s2, test_itoa
        lw    $s3, 0($s0) # A
        lw    $s4, 4($s0) # B

        # 1. Goi div_sw va in (thuong, du) he thap phan
        move  $a0, $s3
        move  $a1, $s4
        jal   div_sw
        move  $t0, $v0 # thuong sw
        move  $t1, $v1 # du sw

        move  $a0, $t0
        li    $v0, 1 # in so nguyen co dau
        syscall
        la    $a0, sep_msg
        li    $v0, 4
        syscall
        move  $a0, $t1
        li    $v0, 1
        syscall

        # 2. Goi div phan cung va in doi chieu
        la    $a0, hw_msg
        li    $v0, 4
        syscall
        div   $s3, $s4
        mflo  $a0 # thuong hw
        li    $v0, 1
        syscall
        la    $a0, sep_msg
        li    $v0, 4
        syscall
        mfhi  $a0 # du hw
        li    $v0, 1
        syscall

        li    $a0, 10 # xuong dong
        li    $v0, 11
        syscall

        addiu $s0, $s0, 8
        addiu $s1, $s1, 1
        j     loop_mr

test_itoa:
        la    $a0, itoa_msg
        li    $v0, 4
        syscall
        li    $a0, 0x80000000 # -2147483648
        la    $a1, buf
        jal   itoa
        la    $a0, buf
        li    $v0, 4
        syscall
        li    $a0, 10
        li    $v0, 11
        syscall

        li    $v0, 10
        syscall

# div_sw: chia co dau 32-bit ($a0=A, $a1=B -> $v0=thuong, $v1=du)
div_sw:
        addiu $sp, $sp, -16
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)

        move  $s0, $a0 # luu A goc
        move  $s1, $a1 # luu B goc
        xor   $s2, $a0, $a1 # bit 31 = 1 neu A, B trai dau

        bgez  $a0, div_abs_b # lay |A|
        subu  $a0, $zero, $a0
div_abs_b:
        bgez  $a1, div_call_u # lay |B|
        subu  $a1, $zero, $a1
div_call_u:
        jal   divu_sw # $v0 = |A| / |B|

        bgez  $s2, div_calc_rem # neu cung dau -> giu dau thuong
        subu  $v0, $zero, $v0 # trai dau -> dao dau thuong
div_calc_rem:
        move  $s2, $v0 # luu thuong Q
        move  $a0, $s2
        move  $a1, $s1
        jal   mult_sw # tinh Q * B ($v0 = 32 bit thap)
        subu  $v1, $s0, $v0 # so du = A - Q * B
        move  $v0, $s2 # tra ve thuong Q

        lw    $s2, 0($sp)
        lw    $s1, 4($sp)
        lw    $s0, 8($sp)
        lw    $ra, 12($sp)
        addiu $sp, $sp, 16
        jr    $ra

# itoa: doi so co dau $a0 sang chuoi tai $a1 -> $v0 = do dai chuoi
itoa:
        addiu $sp, $sp, -8
        sw    $ra, 4($sp)
        sw    $s0, 0($sp)

        li    $s0, 0 # cong them 1 neu co dau '-'
        bgez  $a0, itoa_pos
        li    $t0, 45 # ky tu '-'
        sb    $t0, 0($a1)
        addiu $a1, $a1, 1 # dich con tro buf sang phai 1 byte
        subu  $a0, $zero, $a0 # lay tri tuyet doi khong dau
        li    $s0, 1
itoa_pos:
        jal   utoa # doi phan khong dau
        addu  $v0, $v0, $s0 # tong so ky tu

        lw    $s0, 0($sp)
        lw    $ra, 4($sp)
        addiu $sp, $sp, 8
        jr    $ra

# --- Cac thu tuc ho tro tu TN2 & TN3 (khong dung lenh nhan/chia phan cung) ---
divu_sw:
        bne   $a1, $zero, div_init
        li    $v0, 0xFFFFFFFF
        move  $v1, $a0
        jr    $ra
div_init:
        li    $v0, 0
        move  $v1, $a0
        li    $t0, 0
        li    $t1, 0
        move  $t2, $a1
        li    $t3, 33
div_loop:
        beq   $t3, $zero, div_done
        sltu  $t4, $t0, $t2
        bne   $t4, $zero, div_no_sub
        bne   $t0, $t2, div_do_sub
        sltu  $t4, $v1, $t1
        bne   $t4, $zero, div_no_sub
div_do_sub:
        sltu  $t4, $v1, $t1
        subu  $v1, $v1, $t1
        subu  $t0, $t0, $t2
        subu  $t0, $t0, $t4
        sll   $v0, $v0, 1
        ori   $v0, $v0, 1
        j     div_shift
div_no_sub:
        sll   $v0, $v0, 1
div_shift:
        andi  $t4, $t2, 1
        sll   $t4, $t4, 31
        srl   $t1, $t1, 1
        or    $t1, $t1, $t4
        srl   $t2, $t2, 1
        addiu $t3, $t3, -1
        j     div_loop
div_done:
        jr    $ra

mult_sw:
        addiu $sp, $sp, -8
        sw    $ra, 4($sp)
        sw    $s0, 0($sp)
        xor   $s0, $a0, $a1
        bgez  $a0, m_abs_b
        subu  $a0, $zero, $a0
m_abs_b:
        bgez  $a1, m_do
        subu  $a1, $zero, $a1
m_do:
        jal   multu_sw
        bgez  $s0, m_end
        nor   $v0, $v0, $zero
        nor   $v1, $v1, $zero
        addiu $v0, $v0, 1
        sltiu $t0, $v0, 1
        addu  $v1, $v1, $t0
m_end:
        lw    $s0, 0($sp)
        lw    $ra, 4($sp)
        addiu $sp, $sp, 8
        jr    $ra

multu_sw:
        li    $v0, 0
        li    $v1, 0
        move  $t0, $a0
        li    $t1, 0
        move  $t2, $a1
        li    $t3, 32
mu_loop:
        beq   $t3, $zero, mu_done
        andi  $t4, $t2, 1
        beq   $t4, $zero, mu_shift
        addu  $v0, $v0, $t0
        sltu  $t4, $v0, $t0
        addu  $v1, $v1, $t1
        addu  $v1, $v1, $t4
mu_shift:
        srl   $t4, $t0, 31
        sll   $t1, $t1, 1
        or    $t1, $t1, $t4
        sll   $t0, $t0, 1
        srl   $t2, $t2, 1
        addiu $t3, $t3, -1
        j     mu_loop
mu_done:
        jr    $ra

utoa:
        addiu $sp, $sp, -16
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)
        move  $s0, $a1
        li    $s1, 0
        move  $s2, $a0
        bne   $s2, $zero, utoa_loop
        li    $t0, 48
        sb    $t0, 0($s0)
        sb    $zero, 1($s0)
        li    $v0, 1
        j     utoa_end
utoa_loop:
        beq   $s2, $zero, utoa_rev
        move  $a0, $s2
        li    $a1, 10
        jal   divu_sw
        addiu $v1, $v1, 48
        addu  $t0, $s0, $s1
        sb    $v1, 0($t0)
        addiu $s1, $s1, 1
        move  $s2, $v0
        j     utoa_loop
utoa_rev:
        addu  $t0, $s0, $s1
        sb    $zero, 0($t0)
        move  $a0, $s0
        li    $a1, 0
        addiu $a2, $s1, -1
        jal   rev_range
        move  $v0, $s1
utoa_end:
        lw    $s2, 0($sp)
        lw    $s1, 4($sp)
        lw    $s0, 8($sp)
        lw    $ra, 12($sp)
        addiu $sp, $sp, 16
        jr    $ra

rev_range:
        bge   $a1, $a2, rev_done
        addu  $t0, $a0, $a1
        addu  $t1, $a0, $a2
        lbu   $t2, 0($t0)
        lbu   $t3, 0($t1)
        sb    $t3, 0($t0)
        sb    $t2, 0($t1)
        addiu $a1, $a1, 1
        addiu $a2, $a2, -1
        j     rev_range
rev_done:
        jr    $ra