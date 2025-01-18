.text
.global main

main:
    addi sp, sp, -112     # allocate 112 bytes on the stack
    sw x1, 104(sp)        # save return address
    sw x9, 96(sp)         # save callee-saved registers
    sw x10, 88(sp)
    sw x18, 80(sp)
    sw x19, 72(sp)
    sw x20, 64(sp)
    sw x21, 56(sp)
    sw x22, 48(sp)
    sw x23, 40(sp)
    sw x24, 32(sp)
    sw x25, 24(sp)
    sw x26, 16(sp)
    sw x27, 8(sp)
    addi s0, sp, 112      # set up s0 to point to start of stack frame
    li t0, 0x00104000     # save stack pointer
    sw sp, 0(t0)

    # Enable MISR: Write 0x3/0x5/0x9/0xf to CSR 0x7C3
    li t1, 0xf
    csrw 0x7C3, t1        # Write to CSR 0x7C3 to enable MISR

    # Original instructions
    # Initialize base addresses
    li x1, 0x0001    # Base address 1
    li x2, 0x000A    # Base address 2
    li x3, 0xABCD    # Test data
    li x4, 0xEF01    # More test data

    # Basic store operations with different sizes
    sb x3, 0(x1)     # Store byte
    sh x3, 4(x1)     # Store halfword
    sw x3, 8(x1)     # Store word

    # Basic load operations with different sizes
    lb x5, 0(x1)     # Load byte
    lh x6, 4(x1)     # Load halfword
    lw x7, 8(x1)     # Load word

    # Unsigned load variants
    lbu x9, 0(x1)    # Load byte unsigned
    lhu x10, 4(x1)   # Load halfword unsigned

    # Store with larger offsets
    sb x3, 31(x1)    # Store byte near 32-byte boundary
    sh x3, 62(x1)    # Store halfword near 64-byte boundary
    
    # Load with negative offsets
    lb x12, -1(x2)   # Load byte with negative offset
    lh x13, -2(x2)   # Load halfword with negative offset
    lw x14, -4(x2)   # Load word with negative offset
    
    # Acquire final MISR signature: Read CSR 0x7C4 into x28 (t3)
    csrw 0x7C3, x0        # Write to CSR 0x7C3 to disable MISR
    csrr x2, 0x7C4        # Read final signature from CSR 0x7C4
    sw x2, 4(x1)          # Store signature to memory

    li t0, 0x00104000     # restore stack pointer
    lw sp, 0(t0)
    lw x27, 8(sp)         # restore callee-saved registers
    lw x26, 16(sp)
    lw x25, 24(sp)
    lw x24, 32(sp)
    lw x23, 40(sp)
    lw x22, 48(sp)
    lw x21, 56(sp)
    lw x20, 64(sp)
    lw x19, 72(sp)
    lw x18, 80(sp)
    lw x10, 88(sp)
    lw x9, 96(sp)
    lw x1, 104(sp)        # restore return address
    addi sp, sp, 112      # deallocate stack space
    jr ra                 # return to caller
