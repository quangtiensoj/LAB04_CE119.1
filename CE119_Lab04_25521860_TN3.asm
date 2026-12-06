.data
# Mang 6 gia tri kiem thu theo Buoc 3.3 (N = 25521860, 1000000000 + d = 1000000000)
vals:   .word 0, 7, 10, 4294967295, 25521860, 1000000000
buf:    .space 12                   # vung dem >= 11 byte cho chuoi thap phan

.text
.globl main
main:
        la    $s0, vals             # $s0 = con tro duyet mang gia tri
        li    $s1, 6                # $s1 = so luong phan tu can kiem thu

test_loop:
        beq   $s1, $zero, exit

        lw    $s2, 0($s0)           # nap gia tri x can doi sang chuoi
        move  $a0, $s2              # $a0 = x (khong dau)
        la    $a1, buf              # $a1 = dia chi vung dem
        jal   utoa                  # chuyen x thanh chuoi trong buf

        # In chuoi do utoa tao
        la    $a0, buf
        li    $v0, 4
        syscall

        # In ky tu '/'
        li    $a0, 47               # ma ASCII cua '/'
        li    $v0, 11
        syscall
	
        # In lai gia tri x bang syscall 36 de doi chieu
        move  $a0, $s2
        li    $v0, 36
        syscall

        # Xuong dong
        li    $a0, 10
        li    $v0, 11
        syscall

        addiu $s0, $s0, 4
        addiu $s1, $s1, -1
        j     test_loop

exit:
        li    $v0, 10
        syscall

#----------------------------------------------------------------
# divu_sw: chia hai so nguyen 32 bit khong dau (33 buoc)
#   Tham so : $a0 = so bi chia, $a1 = so chia
#   Tra ve  : $v0 = thuong, $v1 = so du (neu $a1 == 0 -> $v0 = 0xFFFFFFFF, $v1 = $a0)
#   Su dung : $t0-$t4 (thu tuc la, khong dung ngan xep)
#----------------------------------------------------------------
divu_sw:
        bne   $a1, $zero, div_init  # kiem tra so chia == 0
        addiu $v0, $zero, -1        # $v0 = 0xFFFFFFFF
        move  $v1, $a0              # $v1 = so bi chia
        jr    $ra

div_init:
        move  $v0, $zero            # Thuong = 0
        move  $v1, $a0              # So du (32 bit thap) = so bi chia
        move  $t0, $zero            # So du (32 bit cao)  = 0
        move  $t1, $a1              # So chia (32 bit cao) = so chia
        move  $t2, $zero            # So chia (32 bit thap)= 0
        addiu $t3, $zero, 33        # bien dem 33 buoc

div_loop:
        # Kiem tra So chia <= So du (khong dau 64 bit)
        sltu  $t4, $t0, $t1         # rem_hi < div_hi -> So chia > So du
        bne   $t4, $zero, div_no_sub
        sltu  $t4, $t1, $t0         # div_hi < rem_hi -> So chia < So du
        bne   $t4, $zero, div_do_sub
        sltu  $t4, $v1, $t2         # rem_hi == div_hi: neu rem_lo < div_lo -> bo tru
        bne   $t4, $zero, div_no_sub

div_do_sub:
        sltu  $t4, $v1, $t2         # bit muon tu nua thap sang nua cao
        subu  $v1, $v1, $t2         # rem_lo = rem_lo - div_lo
        subu  $t0, $t0, $t1         # rem_hi = rem_hi - div_hi
        subu  $t0, $t0, $t4         # tru them bit muon
        sll   $v0, $v0, 1           # dich trai Thuong 1 bit
        ori   $v0, $v0, 1           # dat bit 0 cua Thuong = 1
        j     div_shift

div_no_sub:
        sll   $v0, $v0, 1           # dich trai Thuong 1 bit (bit 0 = 0)

div_shift:
        # Dich phai logic So chia 64 bit ($t1:$t2) 1 bit
        sll   $t4, $t1, 31          # lay bit 0 cua div_hi dua len bit 31
        srl   $t2, $t2, 1           # dich phai div_lo 1 bit
        or    $t2, $t2, $t4         # chen bit 0 cua div_hi vao bit 31 cua div_lo
        srl   $t1, $t1, 1           # dich phai div_hi 1 bit

        addiu $t3, $t3, -1
        bne   $t3, $zero, div_loop
        jr    $ra

#----------------------------------------------------------------
# rev_range: dao nguoc doan ky tu buf[l..r] tai cho
#   Tham so : $a0 = dia chi vung dem, $a1 = chi so trai l, $a2 = chi so phai r
#   Tra ve  : khong co (dao truc tiep trong bo nho)
#   Su dung : $t0-$t3 (thu tuc la)
#----------------------------------------------------------------
rev_range:
        slt   $t0, $a1, $a2         # neu l >= r thi khong can dao
        beq   $t0, $zero, rr_done
        addu  $t0, $a0, $a1         # $t0 = &buf[l]
        addu  $t1, $a0, $a2         # $t1 = &buf[r]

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
#   Tham so : $a0 = gia tri (khong dau), $a1 = dia chi vung dem (>= 11 byte)
#   Tra ve  : $v0 = so chu so
#   Su dung : $s0-$s2, $ra (cat khung 16 byte), $t0, $t1
#----------------------------------------------------------------
utoa:
        addiu $sp, $sp, -16         # mo dau: cap khung ngan xep 4 word
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)

        move  $s0, $a0              # $s0 = gia tri dang chia
        move  $s1, $a1              # $s1 = dia chi buf
        move  $s2, $zero            # $s2 = dem so chu so

utoa_loop:
        move  $a0, $s0              # so bi chia
        addiu $a1, $zero, 10        # so chia = 10
        jal   divu_sw               # $v0 = thuong, $v1 = so du

        move  $s0, $v0              # cap nhat gia tri = thuong
        addiu $t0, $v1, 48          # doi chu so (0..9) sang ma ASCII ('0'..'9')
        addu  $t1, $s1, $s2         # &buf[count]
        sb    $t0, 0($t1)           # ghi chu so vao vung dem
        addiu $s2, $s2, 1           # count++
        bne   $s0, $zero, utoa_loop # lap tiep neu thuong != 0

        addu  $t1, $s1, $s2         # &buf[count]
        sb    $zero, 0($t1)         # ghi byte 0 ket thuc chuoi

        move  $a0, $s1              # $a0 = buf
        move  $a1, $zero            # $a1 = l = 0
        addiu $a2, $s2, -1          # $a2 = r = count - 1
        jal   rev_range             # dao nguoc chuoi chu so

        move  $v0, $s2              # tra ve $v0 = so chu so

        lw    $s2, 0($sp)           # ket thuc: khoi phuc thanh ghi
        lw    $s1, 4($sp)
        lw    $s0, 8($sp)
        lw    $ra, 12($sp)
        addiu $sp, $sp, 16
        jr    $ra
        
#----------------------------------------------------------------
# utoa: doi so nguyen 32 bit khong dau sang chuoi thap phan (dung divu_sw)
#   Tham so : $a0 = gia tri (khong dau), $a1 = dia chi vung dem (>= 11 byte)
#   Tra ve  : $v0 = so chu so
#   Su dung : $s0-$s2, $ra (cat khung 16 byte), $t0, $t1
#----------------------------------------------------------------
utoa_hw:
        addiu $sp, $sp, -16
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)

        move  $s0, $a0
        move  $s1, $a1
        move  $s2, $zero

utoa_hw_loop:
        addiu $t0, $zero, 10
        divu  $s0, $t0              # chia phan cung cho 10
        mflo  $s0                   # $s0 = thuong
        mfhi  $t0                   # $t0 = so du

        addiu $t0, $t0, 48
        addu  $t1, $s1, $s2
        sb    $t0, 0($t1)
        addiu $s2, $s2, 1
        bne   $s0, $zero, utoa_hw_loop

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
