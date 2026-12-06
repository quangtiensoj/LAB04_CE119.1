.data

pairs:  .word 0x7FFFFFFF, 0x00000001
        .word 0xFFFFFFFF, 0x00000001
        .word 0x80000000, 0x80000000
        .word 0x00000001, 0x00000002
        .word 0x7FFFFFF0, 0x00000020

.text
.globl main
main:
        la    $s0, pairs            # $s0 = con tro duyet mang cac cap word
        li    $s1, 5                # $s1 = so luong cap can kiem thu

test_loop:
        beq   $s1, $zero, exit      # da duyet het 5 cap -> thoat

        lw    $a0, 0($s0)           # nap A vao $a0
        lw    $a1, 4($s0)           # nap B vao $a1
        jal   add_flags             # $v0 = A + B, $v1 = C + 2V

        move  $a0, $v0              # truyen tong 32 bit vao $a0
        move  $a1, $v1              # truyen ma co vao $a1
        jal   print_pair            # in dang hex: tong <space> ma_co

        addiu $s0, $s0, 8           # nhay sang cap tiep theo (2 word = 8 byte)
        addiu $s1, $s1, -1          # giam bien dem
        j     test_loop

exit:
        li    $v0, 10               # ket thuc chuong trinh
        syscall

#----------------------------------------------------------------
# add_flags: cong $a0, $a1 co C va V
#    vao: $a0, $a1 ; dung : $t0, $t1, $t2
#----------------------------------------------------------------
add_flags:
	addu  $v0, $a0, $a1		# $v0 = tong
	sltu  $t0, $v0, $a0		# C = $t0 = (tong < A)
	xor   $t1, $v0, $a0
	xor   $t2, $v0, $a1
	and   $t1, $t1, $t2            # V = (tong xor A) and (tong xor B)
	srl   $t1, $t1, 30             
	or    $v1, $t0, $t1
	jr    $ra
	

#----------------------------------------------------------------
# print_pair (cap san): in $a0 va $a1 dang hex, cach nhau dau cach, roi xuong dong
#   vao: $a0, $a1 ; dung: $t9, $v0 ; khong goi thu tuc khac
#----------------------------------------------------------------
print_pair:
        move  $t9, $a1
        li    $v0, 34               # in so nguyen dang hex
        syscall
        li    $a0, 32               # dau cach
        li    $v0, 11
        syscall
        move  $a0, $t9
        li    $v0, 34
        syscall
        li    $a0, 10               # xuong dong
        li    $v0, 11
        syscall
        jr    $ra
