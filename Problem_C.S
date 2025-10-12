.data

BF16_NAN: .half 0x7FC0
BF16_ZERO: .half 0x0000
BF16_EXP_MASK: .half 0x7F80
BF16_MANT_MASK: .half 0x007F
bf16_t_a: .half 0xFFFF
bf16_t_b: .half 0xFFFF
bf16_t_return: .half 0xFFFF
BF16_INF: .half 0x7F80
# str1: .string "The value is "
# str2: .string "NaN"
# str3: .string "inf"  
# str4: .string "zero"
# str5: .string "\n"


.text
.global main

main:
    li      t0, 0x7FC0
    la      s1, bf16_t_a
    la      s2, bf16_t_b
    ##      isnan/isinf/iszero
    # sh      t0, 0(s1)           # store test data
    # jal     ra, bf16_isnan
    # jal     ra, bf16_isinf
    # jal     ra, bf16_iszero

    ##  fp32_to_bf16
    # lu      a0, 0x56407000
    # jal     ra, f32_to_bf16


    ##  bf16_to_fp32
    li      t0, 0x3f00          # 0.5
    sh      t0, 0(s1)        # change testing data
    jal     ra, bf16_to_fp32

    ##  add
    # li      t0, 0x4040
    # sh      t0, 0(s1)
    # li      t0, 0x3fc0    # 0.25
    # sh      t0, 0(s2)          # second data for addition and multiplication
    # jal     ra, bf16_add

    # ##  sub
    # li      t0, 0x3f00
    # sh      t0, 0(s1)
    # li      t0, 0x3fc0
    # sh      t0, 0(s2)
    # jal     ra, bf16_add

    # ##  mul
    # li      t0, 0x3f00
    # sh      t0, 0(s1)
    # li      t0, 0x3fc0
    # sh      t0, 0(s2)
    # jal     ra, bf16_mul

    # ##  div
    # li      t0, 0x3f00
    # sh      t0, 0(s1)
    # li      t0, 0x3fc0
    # sh      t0, 0(s2)
    # jal     ra, bf16_div

    ##  sqrt
    li          t0, 0x3900
    sh          t0, 0(s1)
    jal         ra, bf16_sqrt
    
    j           end  
    
    # lw    s1, 0(s1)

bf16_isnan:
    # s1 : val
    addi        sp, sp, -4
    sw          ra, 0(sp)
    lhu         t1, 0(s1)
    la          t0, BF16_EXP_MASK
    lhu         t0, 0(t0)
    and         a0, t1, t0
    xor         a0, a0, t0
    sltiu       a0, a0, 0x1
    srli        t0, t0, 0x8
    and         a1, t1, t0
    sltu        a1, x0, a1                                      # if a1 > 0 => true
    and         a0, a0, a1
    # lw    s0, 4(sp)
    lw          ra, 0(sp)
    addi        sp, sp, 4
    jalr        x0, ra, 0


bf16_isinf:
    #   s1 : val
    addi        sp, sp, -4
    sw          ra, 0(sp)
    lhu         t1, 0(s1)
    la          t0, BF16_EXP_MASK
    lhu         t0, 0(t0)
    and         a0, t1, t0
    xor         a0, a0, t0
    sltiu       a0, a0, 0x1
    srli        t0, t0, 0x8
    and         a1, t1, t0
    sltiu       a1, a1, 0x1
    and         a0, a0, a1
    lw          ra, 0(sp)
    addi        sp, sp, 4
    jalr        x0, ra, 0

bf16_iszero:
    #   s1 : val
    addi        sp, sp, -4
    sw          ra, 0(sp)
    lhu         t1, 0(s1)
    # li       t0, 0x7fff
    # and      t1, t1, t0
    sltiu       a0, t1, 0x1
    lw          ra, 0(sp)
    addi        sp, sp, 4
    jalr        x0, ra, 0

f32_to_bf16:
    # a0 : val
    addi        sp, sp, -4
    sw          ra, 0(sp)

    ##  check val is inf/NaN
    srli        t1, a0, 0x17
    andi        t1, t1, 0xff
    xori        t1, t1, 0xff
    beqz        t1, return_bf16

    ##  check rounding
    srli        t1, a0, 0x10
    andi        t1, t1, 0x1
    li          t0, 0x7fff
    add         t1, t0, t1
    add         a0, a0, t1
    j           return_bf16
    

return_bf16:
    srli        a0, a0, 0x10
    addi        t0, a0, 0
    la          a0, bf16_t_return
    sh          t0, 0(a0)
    lw          ra, 0(sp)
    addi        sp, sp, 4
    jalr        x0, ra, 0
    

bf16_to_fp32:
    # s1 : val
    addi        sp, sp, -4
    sw          ra, 0(sp)
    lhu         t0, 0(s1)
    slli        t0, t0, 0x10
    addi        a0, t0, 0
    lw          ra, 0(sp)
    addi        sp, sp, 4
    jalr        x0, ra, 0


##########################
#        bf16_add        #
##########################

# s1 : a, s2 : b
# a2 : exp_a, a3 : exp_b, a4 : mant_a, a5 : mant_b 
# t3 : sign_final, t4: exp_final, t5: mant_final

bf16_add:
    addi        sp, sp, -32
    sw          s2, 28(sp)                                      # save address to b
    sw          s1, 24(sp)
    sw          a1, 20(sp)
    sw          a2, 16(sp)
    sw          a3, 12(sp)
    sw          a4, 8(sp)
    sw          a5, 4(sp)
    sw          ra, 0(sp)
    lhu         s1, 0(s1)
    lhu         s2, 0(s2)     
    srli        t0, s1, 0x7
    andi        a2, t0, 0xff                                    # store exp_a
    srli        t0, s2, 0x7
    andi        a3, t0, 0xff                                    # store exp_b
    andi        a4, s1, 0x7f                                    # store mant_a
    andi        a5, s2, 0x7f                                    # store mant_b
    
#==============initial check==================

#   if a is zero -> return b
    li          t0, 0x7fff
    and         t1, s1, t0
    add         a0, x0, s2                                      # set rv to s2
    beqz        t1, check_zero
#   if b is zero -> return a
    and         t1, s2, t0
    add         a0, x0, s1                                      # set rv to s1
    beqz        t1, check_zero

#   if a is NaN/inf
    xori        t0, a2, 0xff                                    # check exp_a
    add         a1, x0, s2
    beqz        t0, a_is_nan_inf    
    
#   if b is NaN/inf
    xori        t0, a3, 0xff                                    # check exp_b 
    add         a0, x0, s2                                      # set rv to s2 
    beqz        t0, return_arth

# =========== normalization/denormalization ============

    ##  if exp_a is not 0, mant |= 0x80
    sltu        t0, x0, a2                                      # 1 -> exp_a != 0
    slli        t0, t0, 0x7                                     # t0 <<= 7
    or          a4, a4, t0

    ##  if exp_b is not 0, mant |= 0x80
    sltu        t0, x0, a3                                      # 1 -> exp_a != 0
    slli        t0, t0, 0x7
    or          a5, a5, t0

# ============= result_exp ================

    ##  if exp_a == exp_b -> exp_final = exp_a
    add         t4, x0, a2
    bne         a2, a3, result_exp

result_exp:
    ##  current rv = s2

    bgtu        a2, a3, exp_a                                   # if exp_a > exp_b -> exp_a

    ##  if exp_a < exp_b -> mant_a align to mant_b
    add         t4, x0, a3
    sub         t0, a3, a2
    li          t1, 0x8
    bgtu        t0, t1, return_arth
    srl         a4, a4, t0
    j           addition
    

exp_a:
#   if exp_a > exp_b -> mant_b align to mant_a
    add         t4, x0, a2
    add         a0, s1, x0
    sub         t0, a2, a3                                      # check if a2 - a3 > 8
    li          t1, 0x8
    bgtu        t0, t1, return_arth
    srl         a5, a5, t0                                      # mantissa alignment
    j           addition

# ============== mantissa addition/sign decision ==============

addition:

#   current rv = s1
    srli        t3, s1, 0xf                                     # set initial sign_final to sign_a
    add         t5, a4, a5                                      # mant_final = mant_a + mant_b

    xor         t0, s1, s2                                      # if 0 -> sign_a == sign_b   
    srli        t0, t0, 0xf
    bnez        t0, mant_sub                                    # if 1 -> sign_a != sign_b
   
    
check_overflow:
    ##  if value is zero
        
    ##  if value is overflow
    li          t1, 0x100
    # and     t0, t5, t1
    bge         t5, t1, add_overflow
    j           set_return


a_is_nan_inf:
#   a is NaN : return a, a is inf : check b
    sltiu       t0, a4, 0x1                                     # 1-> a is inf
    xori        t1, a3, 0xff       
    sltiu       t1, t1, 0x1                                     # 1-> b is NaN/inf
    and         t0, t0, t1
    bnez        t0, b_is_nan_inf
    j           return_arth


b_is_nan_inf:
#   b is NaN : return b, b is inf : (sign_a == sign_b)? b : NaN
    ##   a0 -> s2, a1 -> s1
    add         a0, x0, s2
    add         a1, x0, s1
    sltiu       t0, a5, 0x1                                     # 1 -> b is inf
    xor         t1, a0, a1
    srli        t1, t1, 0xf                                     # 1-> b has different sign bit   
    and         t0, t0, t1                                      # 1-> return NaN
    beqz        t0, return_arth                                 # if 0 -> return b
    li          a0, 0x7FC0
    j           return_arth

    

mant_sub:
#   t1 : mant_a, t2 : mant_b
#   assume mant_a > mant_b
#   after substraction, perform normalization
    bltu        a4, a5, flip                                    # if mant_a < mant_b : t1 -> mant_b, t2 -> mant_a, t3(sign_final) -> sign_b  
    sub         t5, a4, a5
    beqz        t5, is_zero          
    j           clz

flip:
#   mant_b > mant_a
#   after substraction, perform normalization
    srli        t3, s2, 0xf                                     # sign_final = sign_b
    sub         t5, a5, a4
    beqz        t5, is_zero
    j           clz

clz:
#   t1 = 0x80
    li          t1, 0x80 
    and         t2, t1, t5
    bnez        t2, set_return
    
clz_loop:
    slli        t5, t5, 0x1                                     # t5 <<= 1
    addi        t4, t4, -1                                      # exp_final -= 1
    blez        t4, is_zero                                     # if exp_final <= 0 -> return zero
    and         t2, t1, t5                                      # t2 = 0x80 & mant_final
    beqz        t2, clz_loop                                    # if mant_final not normalized -> continue clz
    j           set_return

add_overflow:
#   t4 : exp_final, t5 : mant_final
    srli         t5, t5, 0x1
    addi         t4, t4, 0x1
    li           t0, 0xff
    bge          t4, t0, is_inf                                 # if exp_final exceeds 0xff -> return inf
    j            set_return


check_zero:
    li          t0, 0x7fff
    and         t0, a0, t0
    bnez        t0, return_arth                                 # if not +-0 -> rv remain
    add         a0, x0, t0
    j           return_arth



##########################
#        bf16_sub        #
##########################

bf16_sub:
    addi        sp, sp, -8
    lw          t0, 0(s2)
    sw          t0, 4(sp)
    sw          ra, 0(sp)
    li          t1, 0x8000
    xor         t0, t0, t1
    sw          t0, 0(s2)
    jal         ra, bf16_add
    lw          t0, 4(sp)
    sw          t0, 0(s2)
    lw          ra, 0(sp)
    addi        sp, sp, 8
    jalr        x0, ra, 0



##########################
#        bf16_mul        #
##########################

#   exp_a : a2, exp_b : a3, mant_a : a4, mant_b : a5
#   a : s1, b : s2
#   sign_final : t3, exp_fianl : t4, mant_final : t5

bf16_mul:

    ##  store useful data
    addi        sp, sp, -32
    sw          s2, 28(sp)                                      # save address to b
    sw          s1, 24(sp)
    sw          a1, 20(sp)
    sw          a2, 16(sp)
    sw          a3, 12(sp)
    sw          a4, 8(sp)
    sw          a5, 4(sp)
    sw          ra, 0(sp)
    ##  load value to s1/s2
    lhu         s1, 0(s1)
    lhu         s2, 0(s2)  
    ##  bit masking   
    srli        t0, s1, 0x7
    andi        a2, t0, 0xff                                    # store exp_a
    srli        t0, s2, 0x7
    andi        a3, t0, 0xff                                    # store exp_b
    andi        a4, s1, 0x7f                                    # store mant_a
    andi        a5, s2, 0x7f                                    # store mant_b

    ##  decide sign_final
    srli        t0, s1, 0xf
    srli        t1, s2, 0xf
    xor         t3, t0, t1    

# ============== initial check ==================

    xori        t0, a2, 0xff                                    # check a
    add         a0, x0, s1                                      # set rv = s1
    add         t1, x0, s2                                      # set checked value = s2 
    beqz        t0, mul_is_nan_inf

    xori        t0, a3, 0xff                                    # check b
    add         a0, x0, s2
    add         t1, x0, s1
    beqz        t0, mul_is_nan_inf

    li          t0, 0x7fff
    and         t1, s1, t0
    and         t2, s2, t0
    sltiu       t1, t1, 0x1                                     # 1 -> a is +-0
    sltiu       t2, t2, 0x1                                     # 1 -> b is +-0
    or          t0, t1, t2                                      # 1 -> return +-0
    bnez        t0, is_zero

# ================= normalization ========================

check_a_exp: 
    ##   a1 : offset for normalization
    add         a1, x0, x0                                      # initialize offset -> 0
    bnez        a2, check_b_exp                                 # if a is normal -> skip normalization
    addi        a2, x0, 0x1                                     # set exp_a = 1
    jal         ra, normalization_a
    sub         a2, a2, a1                                      # 1 - offset_a
    sll         a4, a4, a1                                      # mant_a <<= offset
    j           check_b_exp

normalization_a:
#   t1 = 0x80, a4 : mant
    li          t1, 0x80
    add         t2, x0, a4 
    and         t0, t1, t2
    beqz        t0, normalization_loop
    jalr        x0, ra, 0

check_b_exp:
    add         a1, x0, x0                                      # initialize offset -> 0
    bnez        a3, mant_mul                                    # if b is normal -> skip normalization
    addi        a3, x0, 0x1
    jal         ra, normalization_b
    sub         a3, a3, a1                                      # 1 - offset_b
    sll         a5, a5, a1

    j           mant_mul

normalization_b:
#   t1 = 0x80, a4 : mant
    li          t1, 0x80
    add         t2, x0, a5 
    and         t0, t1, t2
    beqz        t0, normalization_loop
    jalr        x0, ra, 0
    
normalization_loop:
#   t2 : mant
    slli        t2, t2, 0x1                                     # t2 <<= 1
    addi        a1, a1, 1                                       # exp_offset += 1
    and         t0, t1, t2                                      # t0 = 0x80 & mant_final
    beqz        t0, normalization_loop                          # if mant_final not normalized -> continue clz
    jalr        x0, ra, 0    

# ==================== multiplication =======================

mant_mul:
    ## every mantissa must include leading 1
    ori         a4, a4, 0x80
    ori         a5, a5, 0x80
    add         t5, x0, x0                                      # initialize mant_final

mant_mul_loop:
#   a4 * a5 (mant_a * mant_b)
    andi        t0, a5, 0x1                                     # 1 -> ++a
    beqz        t0, skip_add                                    # 0 -> skip addition
    add         t5, t5, a4

skip_add:
    slli        a4, a4, 0x1                                     # a *= 2
    srli        a5, a5, 0x1
    bnez        a5, mant_mul_loop

##  decide multiplied exp
exp_mul:
    andi        t5, t5, 0x7f
    add         t4, a2, a3
    addi        t4, t4, -127                                    # exp_a + exp_b + offset - 127

##  check mantissa overflow
mant_overflow:
    li          t0, 0x8000
    and         t0, t0, t5                                      # if mant_final overflow : mant_final >> 8
    srli        t5, t5, 0x7
    beqz        t0, exp_check                                   # if not overflow : skip to exp_mul
    srli        t5, t5, 0x1     
    addi        t4, t4, 0x1                                     # exp_final++ if mant overflow

exp_check:
    andi        t5, t5, 0x7f                                    # mantissa only take the last 7 bits
    li          t0, 0xff
    bge         t4, t0, is_inf
    ble         t4, x0, denormal_exp
    j           set_return

denormal_exp:
#   if exp_final < -6 -> return 0
#   mant_final disclude the hidden leading 1
    li          t0, -6
    ble         t4, t0, is_zero
    li          t0, 1
    sub         t0, t0, t4                                      # t0 : 1 - exp_final
    srl         t5, t5, t0                                      # mant_final >>= t0  
    j           set_return 

mul_is_nan_inf:
#   t1 : checked value
#   if a is inf -> return inf/NaN, if a is NaN -> return a
    andi        t0, a0, 0x7f
    beqz        t0, check_multi_value                           # if a is inf, check another value
    j           return_arth

check_multi_value:
#   t1 : checked value
#   if checked value is not NaN && is not 0 -> return +-inf
    li          t0, 0x7fff
    and         t1, t1, t0
    beqz        t1, is_NaN                                      # if checked value is 0 -> return NaN
    xori        t0, t1, 0x7f
    slt         t0, x0, t0                                      # 1 -> checked value mant > 0
    srli        t1, t1, 0x7
    xori        t1, t1, 0xff    
    sltiu       t1, t1, 0x1                                     # 1 -> checked value exp == 0xff
    and         t1, t1, t0                                      # 1 -> checked value is NaN
    bnez        t1, is_NaN
    j           is_inf
    


##########################
#        bf16_div        #
##########################

bf16_div:

    ##  store useful data
    addi        sp, sp, -32
    sw          s2, 28(sp)                                      # save address to b
    sw          s1, 24(sp)
    sw          a1, 20(sp)
    sw          a2, 16(sp)
    sw          a3, 12(sp)
    sw          a4, 8(sp)
    sw          a5, 4(sp)
    sw          ra, 0(sp)
    ##  load value to s1/s2
    lhu         s1, 0(s1)
    lhu         s2, 0(s2)  
    ##  bit masking   
    srli        t0, s1, 0x7
    andi        a2, t0, 0xff                                    # store exp_a
    srli        t0, s2, 0x7
    andi        a3, t0, 0xff                                    # store exp_b
    andi        a4, s1, 0x7f                                    # store mant_a
    andi        a5, s2, 0x7f                                    # store mant_b

    ##  decide sign_final
    srli        t0, s1, 0xf
    srli        t1, s2, 0xf
    xor         t3, t0, t1  

#==============initial check==================
    ##  check b
    xori        t0, a3, 0xff
    add         a0, x0, s2
    beqz        t0, div_b_is_nan_inf

    ##  check zero
    add         t0, a2, a4
    slt         t1, x0, t0                                      # 0 -> a is zero
    add         t0, a3, a5
    slt         t2, x0, t0                                      # 0 -> b is zero
    and         t0, t1, t2
    beqz        t0, div_check_zero                              # 0 -> a/b is zero

    ##  check a
    xori        t0, a2, 0xff
    add         a0, x0, s1
    add         t1, x0, s2
    beqz        t0, div_a_is_nan_inf

# ================= normalization ========================

    ##  set a
    slt         t0, x0, a2                                      # 1 -> exp_a > 0
    slli        t0, t0, 7                                       # 0x80 or 0x0
    or          a4, a4, t0

    ## set b
    slt         t0, x0, a3
    slli        t0, t0, 0x7
    or          a5, a5, t0


# ==================== mant division ==========================

division:
#   a1 : temporary count
    slli        a4, a4, 0xf                                     # mant_a <<= 15
    slli        a5, a5, 0x10                                    # mant_b <<= 16 
    addi        a1, x0, 0x10                                    # a1 = 16
    addi        t0, x0, 0                                       # loop count = 0
    addi        t1, x0, 0                                       # quotient = 0
    j           division_loop

division_loop:
#   a1 : 16
#   t0 : loop count, t1 : quotient, a4 : mant_a, a5 : mant_b
    beq         t0, a1, exp_div
    slli        t1, t1, 1                                       # quotient <<= 1
    srli        a5, a5, 1 
    blt         a4, a5, skip_sub
    sub         a4, a4, a5
    addi        t1, t1, 1

skip_sub:
    addi        t0, t0, 1
    j           division_loop

exp_div:
    add         t5, x0, t1                                      # t5 = quotient
    sub         t4, a2, a3
    addi        t4, t4, 127                                     # result_exp = exp_a - exp_b +127
    sltiu       t0, a2, 1                                       # 1 -> exp_a is 0
    sub         t4, t4, t0                                      # result_exp - 1 (exp_a == 0)
    sltiu       t0, a3, 1                                       # 1 -> exp_b is 0
    add         t4, t4, t0                                      # result_exp ++ (exp_b ==0)

mant_div:
#   if quotient overflow -> shift 8
#   else -> normalize
    li          t0, 0x8000

shift_loop:
    and         t1, t5, t0
    bnez        t1, shift_8                                     # if & 0x8000 == 1 -> shift 8
    slli        t5, t5, 1
    addi        t4, t4, -1
    ble         t4, x0, is_zero
    beqz        t1, shift_loop

shift_8:
#   take the last 8 bit of quotient
    srli        t5, t5, 8
    andi        t5, t5, 0x7f
    li          t0, 0xff
    bge         t4, t0, is_inf
    j           set_return
    
div_b_is_nan_inf:
#   if b is NaN -> return b
#   else -> check a
    andi        t0, a0, 0x7f
    beqz        t0, check_div_value
    j           return_arth

check_div_value:
#   if a is NaN -> return NaN
#   else -> return zero
    slt         t0, x0, a4                                      # 1 -> mant is not zero
    xori        t2, a2, 0xff
    sltiu       t2, t2, 1                                       # 1 -> exp == 0xff
    and         t0, t0, t2    
    bgtz        t0, is_NaN                                      # 1 -> a is NaN
    j           is_zero

div_a_is_nan_inf:
#   if a is inf -> return inf
#   if a is NaN -> return a
    andi        t0, a0, 0x7f
    beqz        t0, is_inf
    j           return_arth

div_check_zero:
#   if a = b = 0 -> return NaN 
#   if a is zero -> return 0
#   if b is zero -> return inf
#   t1 : a is zero, t2 : b is zero
    xor         t0, t1, t2
    beqz        t0, is_NaN                                      # if a,b are zero -> NaN
    beqz        t1, is_zero                                     # if a is zero -> 0
    j           is_inf                                          # if b is zero -> +-inf

###########################
#        bf16_sqrt        #
###########################

#   t3 : result_bit, t4 : result_exp, t5 : result_mant
#   t3 ~ t5 also refer to sign_a, exp_a, mant_a
bf16_sqrt:
    addi        sp, sp, -16
    sw          a5, 12(sp)
    sw          a4, 8(sp)
    sw          s1, 4(sp)
    sw          ra, 0(sp)  

    ##  load value to s1
    lhu         s1, 0(s1)    

    ##  bit masking
    srli        t3, s1, 15                                      # store sign_a
    srli        t4, s1, 7
    andi        t4, t4, 0xff                                    # store exp_a
    andi        t5, s1, 0x7f                                    # store mant_a

# ============== initial check ==================
#   if exp_a == 0 -> zero (including exp_a == mant_a == 0) 
#   if sign_a < 0 -> NaN 
#   if exp_a == 0xff -> return a (including +inf and NaN)
    add         a0, x0, x0
    beqz        t4, return_sqrt
    bnez        t3, is_NaN
    andi        t3, t3, 0
    add         a0, x0, s1
    xori        t0, t4, 0xff
    beqz        t0, return_sqrt

# ==================== exp_a/2 ==========================
#   if exp_a is odd -> mant_a * 2, exp_a - 1
    # addi        t4, t4, -127                                  # obtain the actual exponent value
    ori         t5, t5, 0x80                                    # mant normal

    ##  decide exp_a is odd/even
    andi        t0, t4, 1
    beqz        t0, skip_odd                                    # if exp_a is even -> exp_a/2
    addi        t4, t4, -1                                      # substracting exp_a with 1 to form a even exp
    slli        t5, t5, 1                                       # mant_a *= 2

skip_odd:
#   result_exp = exp_a/2
    slli        t5, t5, 1                                       # mant_a *= 2 (2^-127 = 2^-128*2)
    srli        t4, t4, 1                                       # exp_a/2 (actual value)
    addi        t4, t4, -64                                     # exp_a/2 - 128/2 = exp_a/2-64
    addi        a4, t4, 127                                     # result_exp 

# ===================== mant sqrt =========================
#   t0 : low, t1 : high, t2 : mid, t3 : product

    ##  initialize low and high value
    addi        t0, x0, 90
    addi        t1, x0, 256       

mant_sqrt:
    add         t2, t0, t1
    srli        t2, t2, 1                                       # mid = (low + high)/2
    add         t4, x0, t2                                      # t4 : multiplicant
    add         t6, x0, t2                                      # t6 : multiplier
    add         t3, x0, x0                                      # t3 : product
mid_mul:
#   mid*mid = t4 * t6
#   t3 = mid*mid
#   t5 : mant_a
    andi        t0, t6, 1
    beqz        t0, skip_mul_add
    add         t3, t3, t4
skip_mul_add:
    slli        t4, t4, 1
    srli        t6, t6, 1
    bnez        t6, mid_mul

    ##  if t3 <= t5 -> result_mant
    srli        t3, t3, 7                                       # sq = mid*mid/128
    ble         t3, t5, result_mant
    addi        t1, t2, -1                                      # high = mid - 1
    ble         t0, t1, mant_sqrt
    # j           sqrt_mant_normalization

result_mant:
    add         a5, x0, t2
    addi        t0, t2, 1                                       # low = mid + 1
    ble         t0, t1, mant_sqrt

# ===================== mant normalization =========================
sqrt_mant_normalization:

    ##  if result_mant >= 256 -> result_mant >>= 1, result_exp++
    andi        t0, a5, 0x100
    srli        t0, t0, 7
    srl         a5, a5, t0
    add         a4, a4, t0

    ##  if result_mant < 128 -> normalization
    li          t0, 0x80
    add         a1, x0, x0
    bge         a5, t0, set_result
normalization_mant_sqrt:
    slli        a5, a5, 1
    addi        a4, a4, -1
    and         t1, t0, a5
    beqz        t1, normalization_mant_sqrt

set_result:
    andi        a5, a5, 0x7f
    ##  if result_exp <= 0 -> return zero
    add         a0, x0, x0
    blez        a4, return_sqrt

    ##  if result_exp >= 0xff -> return inf
    li          t0, 0x7f80
    add         a0, x0, t0
    li          t0, 0xff
    bge         a4, t0, return_sqrt

    andi        a4, a4, 0xff
    slli        a4, a4, 7
    or          a0, a4, a5
    j           return_sqrt

return_sqrt:
    lw          a5, 12(sp)
    lw          a4, 8(sp)
    lw          s1, 4(sp)
    lw          ra, 0(sp)
    addi        sp, sp, 16
    jalr        x0, ra, 0
    


# ============ universal label ==================
is_zero:
#   return zero
    slli        a0, t3, 0xf
    j           return_arth

is_NaN:
#   set return value to NaN
    la          a0, BF16_NAN
    lhu         a0, 0(a0)
    j           return_arth 

is_inf:
#   return +-inf
    li          t0, 0x7f80
    slli        t3, t3, 0xf
    or          a0, t3, t0
    j           return_arth

# ============ form result ==================
set_return:

    li          t0, 0xff
    and         t4, t4, t0
    slli        t4, t4, 0x7
    li          t0, 0x7f
    and         t5, t5, t0
    or          a0, t4, t5
    slli        t3, t3, 0xf
    or          a0, a0, t3
    j           return_arth

return_arth:
    lw          s2, 28(sp)
    lw          s1, 24(sp)
    lw          a1, 20(sp)
    lw          a2, 16(sp)
    lw          a3, 12(sp)
    lw          a4, 8(sp)
    lw          a5, 4(sp)
    lw          ra, 0(sp) 
    addi        sp, sp, 32
    jalr        x0, ra, 0

end:
    li          a7, 10
    ecall 
    # test sqrt

