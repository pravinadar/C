	.file	"main.c"
	.text
	.section	.rodata.str1.1,"aMS",@progbits,1
.LC0:
	.string	"Result: %d\n"
.LC1:
	.string	"Initialized global: %d\n"
.LC2:
	.string	"Uninitialized global: %d\n"
	.section	.text.startup,"ax",@progbits
	.p2align 4
	.globl	main
	.type	main, @function
main:
.LFB11:
	.cfi_startproc
	pushq	%rbx
	.cfi_def_cfa_offset 16
	.cfi_offset 3, -16
	movl	$20, %esi
	movl	$10, %edi
	call	add@PLT
	movl	%eax, %ebx
	call	greet@PLT
	movl	%ebx, %esi
	leaq	.LC0(%rip), %rdi
	xorl	%eax, %eax
	call	printf@PLT
	movl	global_initialized(%rip), %esi
	leaq	.LC1(%rip), %rdi
	xorl	%eax, %eax
	call	printf@PLT
	movl	global_uninitialized(%rip), %esi
	leaq	.LC2(%rip), %rdi
	xorl	%eax, %eax
	call	printf@PLT
	xorl	%eax, %eax
	popq	%rbx
	.cfi_def_cfa_offset 8
	ret
	.cfi_endproc
.LFE11:
	.size	main, .-main
	.globl	global_uninitialized
	.bss
	.align 4
	.type	global_uninitialized, @object
	.size	global_uninitialized, 4
global_uninitialized:
	.zero	4
	.globl	global_initialized
	.data
	.align 4
	.type	global_initialized, @object
	.size	global_initialized, 4
global_initialized:
	.long	100
	.ident	"GCC: (Debian 14.2.0-19) 14.2.0"
	.section	.note.GNU-stack,"",@progbits
