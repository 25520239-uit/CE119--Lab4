# CE119 Lab 04 - Mở rộng: Chia có dấu và đổi số có dấu sang chuỗi
# Nguyễn Hải Đăng - 25520239

        .data
# 5 cặp (dividend, divisor) ở Bảng 16
dpairs: .word 7, 2
        .word -7, 2
        .word 7, -2
        .word -7, -2
        .word 0x80000000, -1
# Các giá trị để test itoa
values: .word 0, -1, 2147483647, -2147483648
buf:    .space 12                   # dấu + 10 chữ số + null

        .text
        .globl main
main:
        # Mỗi cặp in 2 dòng: div_sw rồi div (quotient remainder)
        la    $s0, dpairs           # con trỏ tới cặp hiện tại
        li    $s1, 5                # số cặp còn lại
div_loop:
        lw    $s2, 0($s0)           # dividend
        lw    $s3, 4($s0)           # divisor

        move  $a0, $s2
        move  $a1, $s3
        jal   div_sw
        move  $a0, $v0
        move  $a1, $v1
        jal   print_dec

        div   $s2, $s3              # div của phần cứng (signed)
        mflo  $a0
        mfhi  $a1
        jal   print_dec

        addiu $s0, $s0, 8
        addiu $s1, $s1, -1
        bne   $s1, $zero, div_loop

        li    $a0, 10
        li    $v0, 11
        syscall

        # itoa: in "itoa string/value" cho từng giá trị
        la    $s0, values
        li    $s1, 4
str_loop:
        lw    $a0, 0($s0)
        la    $a1, buf
        jal   itoa
        la    $a0, buf
        li    $v0, 4
        syscall
        li    $a0, 47               # dấu '/'
        li    $v0, 11
        syscall
        lw    $a0, 0($s0)
        li    $v0, 1                # in signed
        syscall
        li    $a0, 10
        li    $v0, 11
        syscall
        addiu $s0, $s0, 4
        addiu $s1, $s1, -1
        bne   $s1, $zero, str_loop

        li    $v0, 10
        syscall

# div_sw: chia signed 32 bit, dùng divu_sw
#   quotient làm tròn về 0, remainder cùng dấu với dividend
# Input:  $a0 = dividend, $a1 = divisor (signed)
# Output: $v0 = quotient, $v1 = remainder
div_sw:
        addiu $sp, $sp, -12
        sw    $ra, 8($sp)
        sw    $s0, 4($sp)
        sw    $s1, 0($sp)

        move  $s0, $a0              # bit 31 = sign của remainder
        xor   $s1, $a0, $a1         # bit 31 = sign của quotient
        # Lấy trị tuyệt đối, dùng subu để 0x80000000 không bị lỗi
        bgez  $a0, ds_a_pos
        subu  $a0, $zero, $a0
ds_a_pos:
        bgez  $a1, ds_b_pos
        subu  $a1, $zero, $a1
ds_b_pos:
        jal   divu_sw

        bgez  $s1, ds_q_pos
        subu  $v0, $zero, $v0
ds_q_pos:
        bgez  $s0, ds_done
        subu  $v1, $zero, $v1
ds_done:
        lw    $s1, 0($sp)
        lw    $s0, 4($sp)
        lw    $ra, 8($sp)
        addiu $sp, $sp, 12
        jr    $ra

# itoa: đổi số signed sang chuỗi thập phân, phần giá trị tuyệt đối dùng utoa
# Input:  $a0 = value, $a1 = địa chỉ buffer (ít nhất 12 byte)
# Output: $v0 = độ dài chuỗi (tính cả dấu)
itoa:
        addiu $sp, $sp, -8
        sw    $ra, 4($sp)
        sw    $s0, 0($sp)

        move  $s0, $zero            # = 1 nếu đã ghi dấu '-'
        bgez  $a0, it_pos
        li    $t0, 45               # dấu '-'
        sb    $t0, 0($a1)
        addiu $a1, $a1, 1
        subu  $a0, $zero, $a0       # 0x80000000 vẫn thành 2147483648 khi coi là unsigned
        li    $s0, 1
it_pos:
        jal   utoa
        addu  $v0, $v0, $s0

        lw    $s0, 0($sp)
        lw    $ra, 4($sp)
        addiu $sp, $sp, 8
        jr    $ra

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

# print_dec: giống print_pair nhưng in $a0 và $a1 dạng thập phân signed
# Input:  $a0, $a1
print_dec:
        move  $t9, $a1
        li    $v0, 1
        syscall
        li    $a0, 32
        li    $v0, 11
        syscall
        move  $a0, $t9
        li    $v0, 1
        syscall
        li    $a0, 10
        li    $v0, 11
        syscall
        jr    $ra
