.data
# Mang 5 cap kiem thu theo Bang 10 (N = 25521860 = 0x01856EC4, -N = 0xFE7A913C)
pairs:  .word 0xFFFFFFFF, 0xFFFFFFFF
        .word 0x80000000, 0x80000000
        .word 0x7FFFFFFF, 0x80000000
        .word 25521860,   25521860
        .word -25521860,  25521860

.text
.globl main
main:
        la    $s0, pairs            # $s0 = con tro duyet mang cac cap word
        li    $s1, 5                # $s1 = so luong cap can kiem thu

test_loop:
        beq   $s1, $zero, exit      # da duyet het 5 cap -> thoat

        # 1. Goi multu_sw(A, B) va in (cao, thap)
        lw    $a0, 0($s0)
        lw    $a1, 4($s0)
        jal   multu_sw
        move  $a0, $v1
        move  $a1, $v0
        jal   print_pair

        # 2. Chay lenh phan cung multu A, B va in (hi, lo)
        lw    $t0, 0($s0)
        lw    $t1, 4($s0)
        multu $t0, $t1
        mfhi  $a0
        mflo  $a1
        jal   print_pair

        # 3. Goi mult_sw(A, B) va in (cao, thap)
        lw    $a0, 0($s0)
        lw    $a1, 4($s0)
        jal   mult_sw
        move  $a0, $v1
        move  $a1, $v0
        jal   print_pair

        # 4. Chay lenh phan cung mult A, B va in (hi, lo)
        lw    $t0, 0($s0)
        lw    $t1, 4($s0)
        mult  $t0, $t1
        mfhi  $a0
        mflo  $a1
        jal   print_pair

        addiu $s0, $s0, 8            # nhay sang cap tiep theo (2 word = 8 byte)
        addiu $s1, $s1, -1           # giam bien dem
        j     test_loop

exit:
        li    $v0, 10               # ket thuc chuong trinh
        syscall

#----------------------------------------------------------------
# multu_sw: nhan hai so nguyen 32 bit khong dau -> tich 64 bit (32 vong)
#   Tham so : $a0 = so bi nhan, $a1 = so nhan
#   Tra ve  : $v0 = 32 bit thap cua tich, $v1 = 32 bit cao cua tich
#   Su dung : $t0-$t4 (thu tuc la, khong dung ngan xep)
#----------------------------------------------------------------
multu_sw:
        move  $v0, $zero            # Tich (32 bit thap) = 0
        move  $v1, $zero            # Tich (32 bit cao)  = 0
        move  $t0, $a0              # So bi nhan (32 bit thap) = $a0
        move  $t1, $zero            # So bi nhan (32 bit cao)  = 0
        move  $t2, $a1              # So nhan (32 bit) = $a1
        li    $t3, 32               # bien dem 32 vong lap

multu_loop:
        andi  $t4, $t2, 1           # lay LSB cua So nhan
        beq   $t4, $zero, skip_add  # neu LSB == 0 thi bo qua buoc cong

        addu  $v0, $v0, $t0         # cong 32 bit thap
        sltu  $t4, $v0, $t0         # $t4 = bit nho C tu nua thap sang nua cao
        addu  $v1, $v1, $t1         # cong 32 bit cao
        addu  $v1, $v1, $t4         # cong them bit nho C

skip_add:
        srl   $t4, $t0, 31          # lay bit 31 (MSB) cua nua thap So bi nhan
        sll   $t1, $t1, 1           # dich trai nua cao So bi nhan 1 bit
        or    $t1, $t1, $t4         # chuyen bit 31 nua thap sang bit 0 nua cao
        sll   $t0, $t0, 1           # dich trai nua thap So bi nhan 1 bit

        srl   $t2, $t2, 1           # dich phai logic So nhan 1 bit

        addiu $t3, $t3, -1          # giam bien dem vong lap
        bne   $t3, $zero, multu_loop
        jr    $ra

#----------------------------------------------------------------
# mult_sw: nhan hai so nguyen 32 bit co dau bu 2 -> tich 64 bit
#   Tham so : $a0 = A, $a1 = B
#   Tra ve  : $v0 = 32 bit thap cua tich, $v1 = 32 bit cao cua tich
#   Su dung : $s0 (dau tich), $ra (cat khung 8 byte), $t0
#----------------------------------------------------------------
mult_sw:
        addi  $sp, $sp, -8          # cap khung ngan xep 2 word
        sw    $ra, 4($sp)           # cat dia chi tro ve
        sw    $s0, 0($sp)           # cat $s0 cua nguoi goi

        xor   $s0, $a0, $a1         # bit 31 cua $s0 = 1 neu A va B trai dau

        # Lay tri tuyet doi |A| bang subu 
        sra   $t0, $a0, 31
        xor   $a0, $a0, $t0
        subu  $a0, $a0, $t0

        # Lay tri tuyet doi |B| bang subu
        sra   $t0, $a1, 31
        xor   $a1, $a1, $t0
        subu  $a1, $a1, $t0

        jal   multu_sw              # nhan hai tri tuyet doi: ($v1, $v0) = |A| * |B|

        slt   $t0, $s0, $zero       # kiem tra bit 31 cua $s0 == 1 (tich am)?
        beq   $t0, $zero, ms_done   # neu cung dau thi giu nguyen tich duong

        # Doi dau bu 2 cho so 64 bit ($v1, $v0): ~x + 1
        nor   $v0, $v0, $zero
        nor   $v1, $v1, $zero
        addiu $v0, $v0, 1           # cong 1 vao 32 bit thap
        sltiu $t0, $v0, 1           # $t0 = 1 neu $v0 tran ve 0 (co nho C = 1)
        addu  $v1, $v1, $t0         # cong bit nho sang 32 bit cao

ms_done:
        lw    $s0, 0($sp)           # ket thuc: khoi phuc thanh ghi
        lw    $ra, 4($sp)
        addi  $sp, $sp, 8           # thu hoi khung ngan xep
        jr    $ra

#----------------------------------------------------------------
# print_pair (cap san): in $a0 va $a1 dang hex, cach nhau dau cach, roi xuong dong
#   vao: $a0, $a1 ; dung: $t9, $v0 ; khong goi thu tuc khac
#----------------------------------------------------------------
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
