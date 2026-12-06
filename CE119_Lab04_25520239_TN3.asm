# CE119 Lab 04 - TN3: Phép chia và đổi số sang chuỗi thập phân; đo chi phí
# Nguyễn Hải Đăng - 25520239 (N = 25520239, d = 9)

        .data
# 5 cặp (dividend, divisor) ở Bảng 14
dpairs: .word 100, 7
        .word 0xFFFFFFFF, 10
        .word 7, 10
        .word 25520239, 10
        .word 12345, 0
# Các giá trị để test utoa (bước 3.3)
values: .word 0, 7, 10, 4294967295, 25520239, 1000000009
buf:    .space 12

        .text
        .globl main
main:
        # Bước 3.2: chạy divu_sw và divu, in (quotient, remainder)
        la    $s0, dpairs           # con trỏ tới cặp hiện tại
        li    $s1, 5                # số cặp còn lại
div_loop:
        lw    $s2, 0($s0)           # dividend
        lw    $s3, 4($s0)           # divisor

        move  $a0, $s2
        move  $a1, $s3
        jal   divu_sw
        move  $a0, $v0
        move  $a1, $v1
        jal   print_pair

        divu  $s2, $s3              # divu của phần cứng (không check chia 0)
        mflo  $a0
        mfhi  $a1
        jal   print_pair

        addiu $s0, $s0, 8
        addiu $s1, $s1, -1
        bne   $s1, $zero, div_loop

        li    $a0, 10
        li    $v0, 11
        syscall

        # Bước 3.3: in "utoa string/value" cho từng giá trị
        la    $s0, values
        li    $s1, 6
str_loop:
        lw    $a0, 0($s0)
        la    $a1, buf
        jal   utoa
        la    $a0, buf
        li    $v0, 4
        syscall
        li    $a0, 47               # dấu '/'
        li    $v0, 11
        syscall
        lw    $a0, 0($s0)
        li    $v0, 36               # in unsigned
        syscall
        li    $a0, 10
        li    $v0, 11
        syscall
        addiu $s0, $s0, 4
        addiu $s1, $s1, -1
        bne   $s1, $zero, str_loop

        li    $v0, 10
        syscall

# divu_sw: chia unsigned 32 bit (33 bước, remainder và divisor 64 bit)
# Input:  $a0 = dividend, $a1 = divisor
# Output: $v0 = quotient, $v1 = remainder
#   nếu divisor = 0: $v0 = 0xFFFFFFFF, $v1 = dividend
divu_sw:
        bne   $a1, $zero, dv_init
        li    $v0, 0xFFFFFFFF
        move  $v1, $a0
        jr    $ra
dv_init:
        move  $t0, $a0              # remainder (low) = dividend
        move  $t1, $zero            # remainder (high)
        move  $t2, $zero            # divisor (low)
        move  $t3, $a1              # divisor (high) = divisor
        move  $v0, $zero            # quotient
        li    $t4, 33               # số bước còn lại
dv_loop:
        sll   $v0, $v0, 1           # shift left quotient
        # Nếu Divisor > Remainder (64 bit unsigned) thì bỏ qua, không trừ
        sltu  $t5, $t1, $t3
        bne   $t5, $zero, dv_shift
        bne   $t1, $t3, dv_sub
        sltu  $t5, $t0, $t2
        bne   $t5, $zero, dv_shift
dv_sub:
        # Remainder = Remainder - Divisor (64 bit)
        sltu  $t5, $t0, $t2         # borrow từ low
        subu  $t0, $t0, $t2
        subu  $t1, $t1, $t3
        subu  $t1, $t1, $t5
        ori   $v0, $v0, 1           # bit của quotient = 1
dv_shift:
        # Shift right divisor, bit 0 của high sang bit 31 của low
        sll   $t5, $t3, 31
        srl   $t2, $t2, 1
        or    $t2, $t2, $t5
        srl   $t3, $t3, 1
        addiu $t4, $t4, -1
        bne   $t4, $zero, dv_loop
        move  $v1, $t0              # remainder
        jr    $ra

# rev_range: đảo các byte buf[l..r] tại chỗ (lấy từ Lab 03)
# Input:  $a0 = địa chỉ buffer, $a1 = l, $a2 = r
# Output: không có
rev_range:
        addu  $t0, $a0, $a1         # địa chỉ bên trái
        addu  $t1, $a0, $a2         # địa chỉ bên phải
rv_loop:
        sltu  $t2, $t0, $t1
        beq   $t2, $zero, rv_done
        lb    $t2, 0($t0)
        lb    $t3, 0($t1)
        sb    $t3, 0($t0)
        sb    $t2, 0($t1)
        addiu $t0, $t0, 1
        addiu $t1, $t1, -1
        j     rv_loop
rv_done:
        jr    $ra

# utoa: đổi số unsigned sang chuỗi thập phân, chia 10 bằng divu_sw
# Input:  $a0 = value, $a1 = địa chỉ buffer (ít nhất 11 byte)
# Output: $v0 = số chữ số, buffer chứa chuỗi kết thúc bằng 0
utoa:
        addiu $sp, $sp, -16
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)

        move  $s0, $a0              # value
        move  $s1, $a1              # buffer
        move  $s2, $zero            # đếm số chữ số
ut_loop:
        move  $a0, $s0
        li    $a1, 10
        jal   divu_sw
        move  $s0, $v0              # value = value / 10
        addiu $t0, $v1, 48          # đổi remainder sang ASCII
        addu  $t1, $s1, $s2
        sb    $t0, 0($t1)
        addiu $s2, $s2, 1
        bne   $s0, $zero, ut_loop

        addu  $t1, $s1, $s2
        sb    $zero, 0($t1)         # ký tự null kết thúc chuỗi
        # Chữ số đang bị lưu ngược, đảo lại buf[0..count-1]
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

# utoa_hw: giống utoa nhưng dùng divu của phần cứng
# Input:  $a0 = value, $a1 = địa chỉ buffer (ít nhất 11 byte)
# Output: $v0 = số chữ số, buffer chứa chuỗi kết thúc bằng 0
utoa_hw:
        addiu $sp, $sp, -16
        sw    $ra, 12($sp)
        sw    $s0, 8($sp)
        sw    $s1, 4($sp)
        sw    $s2, 0($sp)

        move  $s0, $a0              # value
        move  $s1, $a1              # buffer
        move  $s2, $zero            # đếm số chữ số
uh_loop:
        move  $a0, $s0
        li    $a1, 10
        divu  $a0, $a1
        mflo  $v0
        mfhi  $v1
        move  $s0, $v0              # value = value / 10
        addiu $t0, $v1, 48          # đổi remainder sang ASCII
        addu  $t1, $s1, $s2
        sb    $t0, 0($t1)
        addiu $s2, $s2, 1
        bne   $s0, $zero, uh_loop

        addu  $t1, $s1, $s2
        sb    $zero, 0($t1)         # ký tự null kết thúc chuỗi
        # Chữ số đang bị lưu ngược, đảo lại buf[0..count-1]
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
