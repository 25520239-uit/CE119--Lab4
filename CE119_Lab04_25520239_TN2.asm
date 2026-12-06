# CE119 Lab 04 - TN2: Phép nhân dịch-cộng 32 × 32 → 64 bit
# Nguyễn Hải Đăng - 25520239 (N = 25520239)

        .data
# 5 cặp (A, B) ở Bảng 10
pairs:  .word 0xFFFFFFFF, 0xFFFFFFFF
        .word 0x80000000, 0x80000000
        .word 0x7FFFFFFF, 0x80000000
        .word 25520239, 25520239
        .word -25520239, 25520239

        .text
        .globl main
main:
        la    $s0, pairs            # con trỏ tới cặp hiện tại
        li    $s1, 5                # số cặp còn lại
loop:
        lw    $s2, 0($s0)           # A
        lw    $s3, 4($s0)           # B

        move  $a0, $s2
        move  $a1, $s3
        jal   multu_sw
        move  $a0, $v1
        move  $a1, $v0
        jal   print_pair

        multu $s2, $s3
        mfhi  $a0
        mflo  $a1
        jal   print_pair

        move  $a0, $s2
        move  $a1, $s3
        jal   mult_sw
        move  $a0, $v1
        move  $a1, $v0
        jal   print_pair

        mult  $s2, $s3
        mfhi  $a0
        mflo  $a1
        jal   print_pair

        li    $a0, 10               # xuống dòng giữa các cặp
        li    $v0, 11
        syscall

        addiu $s0, $s0, 8
        addiu $s1, $s1, -1
        bne   $s1, $zero, loop

        li    $v0, 10
        syscall

# multu_sw: nhân unsigned 32 x 32 -> 64 bit (shift-and-add, 32 vòng)
# Input:  $a0 = multiplicand, $a1 = multiplier
# Output: $v0 = low 32 bit, $v1 = high 32 bit của product
multu_sw:
        move  $t0, $a0              # multiplicand (low)
        move  $t1, $zero            # multiplicand (high)
        move  $t2, $a1              # multiplier
        move  $v0, $zero            # product (low)
        move  $v1, $zero            # product (high)
        li    $t3, 32               # số vòng còn lại
mu_loop:
        andi  $t4, $t2, 1
        beq   $t4, $zero, mu_shift
        # Product = Product + Multiplicand (64 bit)
        addu  $v0, $v0, $t0
        sltu  $t5, $v0, $t0         # carry ra từ low
        addu  $v1, $v1, $t1
        addu  $v1, $v1, $t5         # cộng carry vào high
mu_shift:
        # Shift left multiplicand, bit 31 của low sang bit 0 của high
        srl   $t5, $t0, 31
        sll   $t1, $t1, 1
        or    $t1, $t1, $t5
        sll   $t0, $t0, 1
        srl   $t2, $t2, 1           # shift right multiplier
        addiu $t3, $t3, -1
        bne   $t3, $zero, mu_loop
        jr    $ra

# mult_sw: nhân signed 32 x 32 -> 64 bit, dùng multu_sw
# Input:  $a0, $a1 (signed)
# Output: $v0 = low 32 bit, $v1 = high 32 bit của product
mult_sw:
        addiu $sp, $sp, -8
        sw    $ra, 4($sp)
        sw    $s0, 0($sp)

        xor   $s0, $a0, $a1         # bit 31 = sign của product
        # Lấy trị tuyệt đối, dùng subu để 0x80000000 không bị lỗi
        bgez  $a0, ms_a_pos
        subu  $a0, $zero, $a0
ms_a_pos:
        bgez  $a1, ms_b_pos
        subu  $a1, $zero, $a1
ms_b_pos:
        jal   multu_sw

        bgez  $s0, ms_done
        # Đổi dấu product 64 bit: đảo hết bit rồi cộng 1
        nor   $v0, $v0, $zero
        nor   $v1, $v1, $zero
        addiu $v0, $v0, 1
        sltiu $t0, $v0, 1           # carry khi low thành 0
        addu  $v1, $v1, $t0
ms_done:
        lw    $s0, 0($sp)
        lw    $ra, 4($sp)
        addiu $sp, $sp, 8
        jr    $ra

# ----------------------------------------------------------------
# print_pair (cho sẵn): in $a0 và $a1 dạng hex, cách nhau dấu cách, rồi xuống dòng
#   vào: $a0, $a1 ; dùng: $t9, $v0 ; không gọi thủ tục khác
# ----------------------------------------------------------------
print_pair:
        move  $t9, $a1
        li    $v0, 34               # in số nguyên dạng hex
        syscall
        li    $a0, 32               # dấu cách
        li    $v0, 11
        syscall
        move  $a0, $t9
        li    $v0, 34
        syscall
        li    $a0, 10               # xuống dòng
        li    $v0, 11
        syscall
        jr    $ra
