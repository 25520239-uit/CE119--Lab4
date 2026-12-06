# CE119 Lab 04 - TN1: Phép cộng: nhớ và tràn
# Nguyễn Hải Đăng - 25520239 (d = 9)

        .data
# 5 cặp (A, B) ở Bảng 5, cặp cuối là P(9)
pairs:  .word 0x7FFFFFFF, 0x00000001
        .word 0xFFFFFFFF, 0x00000001
        .word 0x80000000, 0x80000000
        .word 0x00000001, 0x00000002
        .word 0x7FFFFFFF, 0x80000000

        .text
        .globl main
main:
        la    $s0, pairs            # con trỏ tới cặp hiện tại
        li    $s1, 5                # số cặp còn lại
loop:
        lw    $a0, 0($s0)
        lw    $a1, 4($s0)
        jal   add_flags
        move  $a0, $v0              # sum
        move  $a1, $v1              # flag C + 2V
        jal   print_pair
        addiu $s0, $s0, 8
        addiu $s1, $s1, -1
        bne   $s1, $zero, loop

        li    $v0, 10
        syscall

# add_flags: tính A + B và 2 flag carry (C), overflow (V)
# Input:  $a0 = A, $a1 = B
# Output: $v0 = A + B (32 bit thấp), $v1 = C + 2V
add_flags:
        addu  $v0, $a0, $a1
        sltu  $v1, $v0, $a0         # C = 1 nếu sum < A (unsigned)
        # V = 1 nếu sign của sum khác sign của cả A và B
        xor   $t0, $v0, $a0
        xor   $t1, $v0, $a1
        and   $t0, $t0, $t1
        srl   $t0, $t0, 31
        sll   $t0, $t0, 1           # 2V
        or    $v1, $v1, $t0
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
