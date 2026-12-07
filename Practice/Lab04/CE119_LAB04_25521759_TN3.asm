.data
div_pairs: .word 100, 7
           .word 0xFFFFFFFF, 10
           .word 7, 10
           .word 25521759, 10 
           .word 12345, 0 
utoa_vals: .word 0, 7, 10, 4294967295, 25521759, 1000000009 
buf:       .space 16 
.text
.globl main
main:
        la    $s0, div_pairs
        li    $s1, 0
        li    $s2, 5
loop_div:
        beq   $s1, $s2, start_utoa
        lw    $s3, 0($s0) # A
        lw    $s4, 4($s0) # B
        # 1. divu_sw
        move  $a0, $s3
        move  $a1, $s4
        jal   divu_sw
        move  $a0, $v0 # thuong
        move  $a1, $v1 # so du
        jal   print_pair
        # 2. divu (phan cung)
        divu  $s3, $s4
        mflo  $a0 # thuong
        mfhi  $a1 # so du
        jal   print_pair
        addiu $s0, $s0, 8
        addiu $s1, $s1, 1
        j     loop_div
start_utoa:
        la    $s0, utoa_vals
        li    $s1, 0
        li    $s2, 6
loop_utoa_test:
        beq   $s1, $s2, end_tn3
        lw    $s3, 0($s0) # gia tri can doi

        move  $a0, $s3
        la    $a1, buf
        jal   utoa

        la    $a0, buf # in chuoi ket qua
        li    $v0, 4
        syscall

        li    $a0, 47 # in dau '/'
        li    $v0, 11
        syscall

        move  $a0, $s3 # in doi chieu bang syscall 36
        li    $v0, 36
        syscall

        li    $a0, 10 # xuong dong
        li    $v0, 11
        syscall

        addiu $s0, $s0, 4
        addiu $s1, $s1, 1
        j     loop_utoa_test

end_tn3:
        li    $v0, 10
        syscall
# divu_sw: chia khong dau 32-bit ($a0=A, $a1=B -> $v0=thuong, $v1=du)
divu_sw:
        bne   $a1, $zero, div_init
        li    $v0, 0xFFFFFFFF # B = 0 -> thuong = 0xFFFFFFFF
        move  $v1, $a0 # so du = A
        jr    $ra
div_init:
        li    $v0, 0 # thuong = 0
        move  $v1, $a0 # so du thap = A
        li    $t0, 0 # so du cao = 0
        li    $t1, 0 # so chia thap = 0
        move  $t2, $a1 # so chia cao = B
        li    $t3, 33 # lap 33 buoc
div_loop:
        beq   $t3, $zero, div_done
        sltu  $t4, $t0, $t2 # so sanh nua cao: du < chia?
        bne   $t4, $zero, div_no_sub
        bne   $t0, $t2, div_do_sub # neu du cao > chia cao -> tru
        sltu  $t4, $v1, $t1 # cao bang nhau -> so sanh nua thap
        bne   $t4, $zero, div_no_sub
div_do_sub:
        sltu  $t4, $v1, $t1 # co muon tu nua thap
        subu  $v1, $v1, $t1 # tru nua thap
        subu  $t0, $t0, $t2 # tru nua cao
        subu  $t0, $t0, $t4 # tru them bit muon
        sll   $v0, $v0, 1 # dich trai thuong
        ori   $v0, $v0, 1 # dat bit 0 = 1
        j     div_shift
div_no_sub:
        sll   $v0, $v0, 1 # chi dich trai thuong
div_shift:
        andi  $t4, $t2, 1 # bit 0 cua so chia cao
        sll   $t4, $t4, 31 # dua len bit 31 cua nua thap
        srl   $t1, $t1, 1 # dich phai so chia thap
        or    $t1, $t1, $t4
        srl   $t2, $t2, 1 # dich phai so chia cao
        addiu $t3, $t3, -1
        j     div_loop
div_done:
        jr    $ra
# utoa: doi so khong dau $a0 sang chuoi thap phan tai $a1 -> $v0 = so chu so
utoa:
        addiu $sp, $sp, -16
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)

        move  $s0, $a1 # dia chi buf
        li    $s1, 0 # dem so chu so
        move  $s2, $a0 # gia tri con lai

        bne   $s2, $zero, utoa_loop
        li    $t0, 48 # truong hop gia tri = 0 -> '0'
        sb    $t0, 0($s0)
        sb    $zero, 1($s0)
        li    $v0, 1
        j     utoa_end
utoa_loop:
        beq   $s2, $zero, utoa_rev
        move  $a0, $s2
        li    $a1, 10
        jal   divu_sw # $v0 = thuong, $v1 = chu so du
        addiu $v1, $v1, 48 # doi sang ASCII
        addu  $t0, $s0, $s1
        sb    $v1, 0($t0)
        addiu $s1, $s1, 1
        move  $s2, $v0
        j     utoa_loop
utoa_rev:
        addu  $t0, $s0, $s1
        sb    $zero, 0($t0) # ket thuc chuoi '\0'
        move  $a0, $s0
        li    $a1, 0
        addiu $a2, $s1, -1
        jal   rev_range # dao nguoc chuoi
        move  $v0, $s1 # tra ve so chu so
utoa_end:
        lw    $s2, 0($sp)
        lw    $s1, 4($sp)
        lw    $s0, 8($sp)
        lw    $ra, 12($sp)
        addiu $sp, $sp, 16
        jr    $ra
# rev_range: dao mang byte tu chi so $a1 den $a2 tai dia chi $a0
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
