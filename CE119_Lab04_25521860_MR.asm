.data
# Cac cap kiem thu cho div_sw vs div (
div_pairs:
        .word  7,            2
        .word -7,            2
        .word  7,           -2
        .word -7,           -2
        .word  25521860,   -10
        .word -25521860,    10
        .word  0x80000000,  -1          # -2147483648 : -1 (tran so co dau)
        .word  12345,        0          # chia cho 0

# Cac gia tri kiem thu cho itoa
itoa_vals:
        .word  0, -7, 25521860, -25521860, 2147483647, -2147483648

buf:    .space 12                       # vung dem >= 12 byte (
str_div:.asciiz "1. Kiem thu div_sw vs div (thuong, so du) \n"
str_ito:.asciiz "\n2. Kiem thu itoa (chuoi / syscall 1) \n"
str_sw: .asciiz "div_sw: "
str_hw: .asciiz " | div: "
str_sep:.asciiz ", "

.text
.globl main
main:
        # 1. Kiem thu div_sw vs div

        la    $a0, str_div
        li    $v0, 4
        syscall

        la    $s0, div_pairs
        li    $s1, 8                    # 8 cap kiem thu

loop_div:
        beq   $s1, $zero, test_itoa_start

        # In "div_sw: "
        la    $a0, str_sw
        li    $v0, 4
        syscall

        # Goi div_sw(A, B)
        lw    $a0, 0($s0)
        lw    $a1, 4($s0)
        jal   div_sw
        move  $s2, $v0                  # $s2 = thuong 
        move  $s3, $v1                  # $s3 = so du 

        # In thuong va so du cua div_sw dang thap phan co dau
        move  $a0, $s2
        li    $v0, 1
        syscall
        la    $a0, str_sep
        li    $v0, 4
        syscall
        move  $a0, $s3
        li    $v0, 1
        syscall

        # In " | div: "
        la    $a0, str_hw
        li    $v0, 4
        syscall

        # Chay lenh phan cung 2 toan hang div $t0, $t1
        lw    $t0, 0($s0)
        lw    $t1, 4($s0)
        div   $t0, $t1
        mflo  $a0                       # thuong (lo)
        li    $v0, 1
        syscall
        la    $a0, str_sep
        li    $v0, 4
        syscall
        mfhi  $a0                       # so du (hi)
        li    $v0, 1
        syscall

        li    $a0, 10                   # xuong dong
        li    $v0, 11
        syscall

        addiu $s0, $s0, 8
        addiu $s1, $s1, -1
        j     loop_div


        # 2. Kiem thu itoa (chuoi / syscall 1) 
test_itoa_start:
        la    $a0, str_ito
        li    $v0, 4
        syscall

        la    $s0, itoa_vals
        li    $s1, 6                    # 6 gia tri kiem thu

loop_itoa:
        beq   $s1, $zero, exit

        lw    $s2, 0($s0)               # nap so nguyen co dau x
        move  $a0, $s2
        la    $a1, buf
        jal   itoa                      # chuyen x sang chuoi trong buf

        # In chuoi do itoa tao ra
        la    $a0, buf
        li    $v0, 4
        syscall

        # In ky tu '/'
        li    $a0, 47
        li    $v0, 11
        syscall

        # In lai x bang syscall 1 de doi chieu
        move  $a0, $s2
        li    $v0, 1
        syscall

        li    $a0, 10
        li    $v0, 11
        syscall

        addiu $s0, $s0, 4
        addiu $s1, $s1, -1
        j     loop_itoa

exit:
        li    $v0, 10
        syscall

#----------------------------------------------------------------
# div_sw: chia hai so nguyen 32 bit co dau bu 2
#   Tham so : $a0 = so bi chia (A), $a1 = so chia (B)
#   Tra ve  : $v0 = thuong, $v1 = so du (= A - thuong * B)
#   Su dung : $s0, $s1, $ra (cat khung 12 byte), $t0, $t1
#----------------------------------------------------------------
div_sw:
        bne   $a1, $zero, dsw_valid     # kiem tra chia cho 0
        addiu $v0, $zero, -1            # $v0 = -1 (0xFFFFFFFF)
        move  $v1, $a0                  # $v1 = so bi chia
        jr    $ra

dsw_valid:
        addiu $sp, $sp, -12             # mo dau: cap khung ngan xep 3 word
        sw    $ra, 8($sp)
        sw    $s0, 4($sp)
        sw    $s1, 0($sp)

        move  $s0, $a0                  # luu so bi chia goc
        move  $s1, $a1                  # luu so chia goc

        # Lay tri tuyet doi |A| bang subu 
        sra   $t0, $a0, 31
        xor   $a0, $a0, $t0
        subu  $a0, $a0, $t0

        # Lay tri tuyet doi |B| bang subu
        sra   $t0, $a1, 31
        xor   $a1, $a1, $t0
        subu  $a1, $a1, $t0

        jal   divu_sw                   # $v0 = |A| / |B|

        # Dao dau thuong neu A va B trai dau
        xor   $t0, $s0, $s1
        slt   $t0, $t0, $zero           # $t0 = 1 neu A va B trai dau
        beq   $t0, $zero, dsw_rem
        subu  $v0, $zero, $v0           # thuong = -thuong

dsw_rem:
        # Tinh so du = so bi chia - thuong * so chia
        mult  $v0, $s1
        mflo  $t1                       # $t1 = 32 bit thap cua (thuong * so chia)
        subu  $v1, $s0, $t1             # $v1 = A - thuong * B

        lw    $s1, 0($sp)               # khoi phuc thanh ghi
        lw    $s0, 4($sp)
        lw    $ra, 8($sp)
        addiu $sp, $sp, 12
        jr    $ra

#----------------------------------------------------------------
# itoa: doi so nguyen 32 bit co dau sang chuoi thap phan ASCII
#   Tham so : $a0 = gia tri co dau, $a1 = dia chi vung dem (>= 12 byte)
#   Tra ve  : $v0 = do dai chuoi (so ky tu, khong tinh '\0')
#   Su dung : $s0, $ra (cat khung 8 byte), $t0
#----------------------------------------------------------------
itoa:
        addiu $sp, $sp, -8
        sw    $ra, 4($sp)
        sw    $s0, 0($sp)

        move  $s0, $zero                # $s0 = 1 neu la so am, 0 neu khong am
        slt   $t0, $a0, $zero           # kiem tra $a0 < 0
        beq   $t0, $zero, itoa_conv

        li    $s0, 1                    # danh dau co ky tu '-'
        li    $t0, 45                   # ma ASCII cua '-'
        sb    $t0, 0($a1)               # ghi '-' vao dau vung dem
        addiu $a1, $a1, 1               # dich con tro sang byte tiep theo
        subu  $a0, $zero, $a0           # lay tri tuyet doi

itoa_conv:
        jal   utoa                      # doi phan tri tuyet doi sang chuoi

        lw    $s0, 0($sp)
        lw    $ra, 4($sp)
        addiu $sp, $sp, 8
        jr    $ra

#----------------------------------------------------------------
# divu_sw: chia hai so nguyen 32 bit khong dau 
#----------------------------------------------------------------
divu_sw:
        bne   $a1, $zero, div_init
        addiu $v0, $zero, -1
        move  $v1, $a0
        jr    $ra

div_init:
        move  $v0, $zero
        move  $v1, $a0
        move  $t0, $zero
        move  $t1, $a1
        move  $t2, $zero
        addiu $t3, $zero, 33

div_loop:
        sltu  $t4, $t0, $t1
        bne   $t4, $zero, div_no_sub
        sltu  $t4, $t1, $t0
        bne   $t4, $zero, div_do_sub
        sltu  $t4, $v1, $t2
        bne   $t4, $zero, div_no_sub

div_do_sub:
        sltu  $t4, $v1, $t2
        subu  $v1, $v1, $t2
        subu  $t0, $t0, $t1
        subu  $t0, $t0, $t4
        sll   $v0, $v0, 1
        ori   $v0, $v0, 1
        j     div_shift

div_no_sub:
        sll   $v0, $v0, 1

div_shift:
        sll   $t4, $t1, 31
        srl   $t2, $t2, 1
        or    $t2, $t2, $t4
        srl   $t1, $t1, 1

        addiu $t3, $t3, -1
        bne   $t3, $zero, div_loop
        jr    $ra

#----------------------------------------------------------------
# rev_range: dao nguoc doan ky tu buf[l..r] tai cho
#----------------------------------------------------------------
rev_range:
        slt   $t0, $a1, $a2
        beq   $t0, $zero, rr_done
        addu  $t0, $a0, $a1
        addu  $t1, $a0, $a2

rr_loop:
        lbu   $t2, 0($t0)
        lbu   $t3, 0($t1)
        sb    $t3, 0($t0)
        sb    $t2, 0($t1)
        addiu $t0, $t0, 1
        addiu $t1, $t1, -1
        sltu  $t2, $t0, $t1
        bne   $t2, $zero, rr_loop

rr_done:
        jr    $ra

#----------------------------------------------------------------
# utoa: doi so nguyen 32 bit khong dau sang chuoi thap phan (dung divu_sw)
#----------------------------------------------------------------
utoa:
        addiu $sp, $sp, -16
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)

        move  $s0, $a0
        move  $s1, $a1
        move  $s2, $zero

utoa_loop:
        move  $a0, $s0
        addiu $a1, $zero, 10
        jal   divu_sw

        move  $s0, $v0
        addiu $t0, $v1, 48
        addu  $t1, $s1, $s2
        sb    $t0, 0($t1)
        addiu $s2, $s2, 1
        bne   $s0, $zero, utoa_loop

        addu  $t1, $s1, $s2
        sb    $zero, 0($t1)

        move  $a0, $s1
        move  $a1, $zero
        addiu $a2, $s2, -1
        jal   rev_range

        move  $v0, $s2

        lw    $s2, 0($sp)
        lw    $s1, 4($sp)
        lw    $s0, 8($sp)
        lw    $ra, 12($sp)
        addiu $sp, $sp, 16
        jr    $ra
