	.file	"main.c"
	.text
	.globl	global_initialized
	.data
	.align 4
	.type	global_initialized, @object
	.size	global_initialized, 4
global_initialized:
	.long	100
	.globl	global_uninitialized
	.bss
	.align 4
	.type	global_uninitialized, @object
	.size	global_uninitialized, 4
global_uninitialized:
	.zero	4
	.section	.rodata
.LC0:
	.string	"Result: %d\n"
.LC1:
	.string	"Initialized global: %d\n"
.LC2:
	.string	"Uninitialized global: %d\n"
	.text
	.globl	main
	.type	main, @function
main:
.LFB0:
	.cfi_startproc
	pushq	%rbp
	.cfi_def_cfa_offset 16
	.cfi_offset 6, -16
	movq	%rsp, %rbp
	.cfi_def_cfa_register 6
	subq	$16, %rsp
	movl	$20, %esi
	movl	$10, %edi
	call	add@PLT
	movl	%eax, -4(%rbp)
	call	greet@PLT
	movl	-4(%rbp), %eax
	movl	%eax, %esi
	leaq	.LC0(%rip), %rax
	movq	%rax, %rdi
	movl	$0, %eax
	call	printf@PLT
	movl	global_initialized(%rip), %eax
	movl	%eax, %esi
	leaq	.LC1(%rip), %rax
	movq	%rax, %rdi
	movl	$0, %eax
	call	printf@PLT
	movl	global_uninitialized(%rip), %eax
	movl	%eax, %esi
	leaq	.LC2(%rip), %rax
	movq	%rax, %rdi
	movl	$0, %eax
	call	printf@PLT
	movl	$0, %eax
	leave
	.cfi_def_cfa 7, 8
	ret
	.cfi_endproc
.LFE0:
	.size	main, .-main
	.ident	"GCC: (Debian 14.2.0-19) 14.2.0"
	.section	.note.GNU-stack,"",@progbits
