# C Compilation Process Documentation

## Initial Files

- `addition_util.c` / `addition_util.h` — defines and declares `int add(int a, int b)`
- `greet.c` / `greet.h` — defines and declares `void greet(void)` (uses `printf` via `<stdio.h>`)
- `main.c` — declares `global_initialized = 100` and `global_uninitialized`, calls `add(10, 20)` and `greet()`, and prints the results via `printf`

### Overview of the Build Pipeline

Turning C source files into a runnable program happens in four distinct stages, each consuming the output of the previous stage:

```text
.c (source) ──[-E]──▶ .i (preprocessed) ──[-S]──▶ .s (assembly) ──[-c]──▶ .o (object) ──[ld]──▶ executable
```

GCC acts as a **compiler driver** that orchestrates all four tools (`cpp`/preprocessor, `cc1`/compiler, `as`/assembler, and `ld`/linker). The flags `-E`, `-S`, and `-c` tell GCC to stop after a specific stage so you can inspect the intermediate artifacts.

---

## Stage 1: Preprocessing

### 1. Generate Preprocessed Source

```bash
gcc -E main.c -o main.i
```

Output: [main.i](main.i)

The file is very large; a mere 18 lines in `main.c` grew into 800+ lines.

**Why?**
- `#include` directives have been expanded textually into the file.
- The declarations from `greet.h` and `addition_util.h` have been inserted.
- `#include <stdio.h>` inserts the contents of that header and all of its transitive standard library dependencies (such as type definitions, `FILE`, and function prototypes like `printf`) into the preprocessed translation unit.

**What else happens during preprocessing?**
- **One translation unit per `.c` file:** Each `.c` file is preprocessed independently (`main.i`, `greet.i`, `addition_util.i`). Headers only supply *declarations* (signatures so the compiler can type-check calls); the *implementations* in `greet.c` and `addition_util.c` stay separate until the linking stage.
- **Macros, conditionals, and comments:** `#define` macros are substituted, `#if`/`#ifdef` blocks are evaluated, and comments are stripped.
- **Line markers:** The preprocessor inserts lines like `# 1 "main.c"` so that later compiler warnings and error messages still point to the original `.c`/`.h` file and line number rather than line numbers in `.i`.

---

## Stage 2: Compilation (Assembly & Optimization)

### 2. Generate Assembly Code

```bash
gcc -S main.c -o main.s
gcc -S greet.c -o greet.s
gcc -S addition_util.c -o addition_util.s
```

This produces `.s` files containing human-readable assembly instructions tailored to your target CPU architecture (`x86-64`) and compiler.

> **Pipeline note:** When you pass a `.c` file to `gcc -S`, GCC runs preprocessing in memory and then compiles that preprocessed source into `.s`. Running `gcc -S main.i -o main.s` skips preprocessing and feeds the `.i` translation unit directly to the compiler (`cc1`).

#### Comparing Optimization Levels

```bash
gcc -S -O0 main.c -o main_O0.s
gcc -S -O2 main.c -o main_O2.s
```

**What are these and how do they optimize?**
`-O0` (GCC's default when no `-O` flag is given) disables optimization so the assembly maps closely to your C statements—making compilation fast and debugging predictable (e.g., local variables stay on the stack). `-O2` enables standard production optimizations: the compiler transforms its internal representation (IR) using passes like constant folding, dead-code elimination, function inlining, and register allocation, which can drastically reshape or eliminate instructions.

---

## Stage 3: Assembly & Object File Inspection

### 3. Compile and Assemble into Object Files

```bash
gcc -c main.c -o main.o
gcc -c greet.c -o greet.o
gcc -c addition_util.c -o addition_util.o
```

**What does `-c` do?**
It runs preprocessing, compilation, and assembly (`as`) to translate each `.c` file into a binary **relocatable object file (`.o`)**, stopping before the final linking step. Compiling each file separately with `-c` is how real multi-file projects achieve incremental builds: editing `greet.c` only requires rebuilding `greet.o` and re-linking, without recompiling `main.c` or `addition_util.c`.

---

### 4. Check File Types

```bash
file main.o greet.o addition_util.o
```

```text
main.o:          ELF 64-bit LSB relocatable, x86-64, version 1 (SYSV), not stripped
greet.o:         ELF 64-bit LSB relocatable, x86-64, version 1 (SYSV), not stripped
addition_util.o: ELF 64-bit LSB relocatable, x86-64, version 1 (SYSV), not stripped
```

**Reading the `file` output:**
- **`ELF 64-bit`:** Uses Linux's Executable and Linkable Format with 64-bit addressing.
- **`LSB`:** Least Significant Byte first (little-endian), standard for `x86-64`.
- **`relocatable`:** Code and data do not have final virtual addresses yet; external references are left unresolved for the linker.
- **`not stripped`:** Symbol tables (`.symtab`, `.strtab`) are intact—which is essential for linking `.o` files and useful for debugging.

---

### 5. Inspect File Metadata

```bash
stat main.o
```

```text
  File: main.o
  Size: 1856            Blocks: 8          IO Block: 4096   regular file
Device: 0,71    Inode: 7036874417775608  Links: 1
Access: (0777/-rwxrwxrwx)  Uid: ( 1000/  pravin)   Gid: ( 1000/  pravin)
Access: 2026-12-15 16:39:19.461836200 +0000
Modify: 2026-12-15 16:39:13.879098100 +0000
Change: 2026-12-15 16:39:13.879098100 +0000
 Birth: -
```

**Why check `stat`?**
- Build tools like `make` compare the `Modify` timestamps of `.c` and `.o` files to decide which object files need to be recompiled.
- Notice `Size: 1856` bytes—this covers ELF headers, machine code, data, and relocation/symbol tables.
- Even though `Access` shows `0777` here (typical on a mounted Windows/WSL filesystem, `Device: 0,71`), a `.o` file cannot be executed directly (`./main.o` fails) because it is not yet linked and has no entry point or program headers.

---

### 6. Inspect ELF Header

```bash
readelf -h main.o
```

```text
ELF Header:
  Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00 
  Class:                             ELF64
  Data:                              2's complement, little endian
  Version:                           1 (current)
  OS/ABI:                            UNIX - System V
  ABI Version:                       0
  Type:                              REL (Relocatable file)
  Machine:                           Advanced Micro Devices X86-64
  Version:                           0x1
  Entry point address:               0x0
  Start of program headers:          0 (bytes into file)
  Start of section headers:          1024 (bytes into file)
  Flags:                             0x0
  Size of this header:               64 (bytes)
  Size of program headers:           0 (bytes)
  Number of program headers:         0
  Size of section headers:           64 (bytes)
  Number of section headers:         13
  Section header string table index: 12
```

**What does `readelf -h main.o` do, and why is it necessary to know?**
`readelf -h` displays the ELF file header, showing the file's architecture, endianness, ELF type (`REL` for relocatable object), entry point, and section/program header layout. Knowing this helps verify target/ABI compatibility across object files and explains why an unlinked `.o` file has `Entry point address: 0x0` and `Number of program headers: 0` (the OS loader only needs program headers on linked executables/shared libraries).

---

### 7. Inspect Section Headers

```bash
readelf -S main.o
```

```text
There are 13 section headers, starting at offset 0x400:

Section Headers:
  [Nr] Name              Type             Address           Offset
       Size              EntSize          Flags  Link  Info  Align
  [ 0]                   NULL             0000000000000000  00000000
       0000000000000000  0000000000000000           0     0     0
  [ 1] .text             PROGBITS         0000000000000000  00000040
       0000000000000077  0000000000000000  AX       0     0     1
  [ 2] .rela.text        RELA             0000000000000000  00000290
       00000000000000f0  0000000000000018   I      10     1     8
  [ 3] .data             PROGBITS         0000000000000000  000000b8
       0000000000000004  0000000000000000  WA       0     0     4
  [ 4] .bss              NOBITS           0000000000000000  000000bc
       0000000000000004  0000000000000000  WA       0     0     4
  [ 5] .rodata           PROGBITS         0000000000000000  000000bc
       000000000000003e  0000000000000000   A       0     0     1
  [ 6] .comment          PROGBITS         0000000000000000  000000fa
       0000000000000020  0000000000000001  MS       0     0     1
  [ 7] .note.GNU-stack   PROGBITS         0000000000000000  0000011a
       0000000000000000  0000000000000000           0     0     1
  [ 8] .eh_frame         PROGBITS         0000000000000000  00000120
       0000000000000038  0000000000000000   A       0     0     8
  [ 9] .rela.eh_frame    RELA             0000000000000000  00000380
       0000000000000018  0000000000000018   I      10     8     8
  [10] .symtab           SYMTAB           0000000000000000  00000158
       00000000000000f0  0000000000000018          11     4     8
  [11] .strtab           STRTAB           0000000000000000  00000248
       0000000000000046  0000000000000000           0     0     1
  [12] .shstrtab         STRTAB           0000000000000000  00000398
       0000000000000061  0000000000000000           0     0     1
Key to Flags:
  W (write), A (alloc), X (execute), M (merge), S (strings), I (info),
  L (link order), O (extra OS processing required), G (group), T (TLS),
  C (compressed), x (unknown), o (OS specific), E (exclude),
  D (mbind), l (large), p (processor specific)
```

**Mapping `main.c` to these sections:**
- **`.text` (`AX`, `0x77` bytes):** Executable machine code for `main()`. Notice `Address` is `0000000000000000` for every section because the linker hasn't placed them in memory yet.
- **`.data` (`WA`, `0x4` bytes):** Stores initialized globals—specifically the 4-byte `int global_initialized = 100`.
- **`.bss` (`WA`, `NOBITS`, `0x4` bytes):** Reserves space for `int global_uninitialized` (which C guarantees is zero-initialized at runtime). Because its type is `NOBITS`, it occupies **0 bytes on disk**—notice `.rodata` starts at the exact same file offset `0x000000bc`!
- **`.rodata` (`A`, `0x3e` bytes):** Read-only data, holding the constant `printf` format strings (`"Result: %d\n"`, etc.).
- **`.rela.text` & `.rela.eh_frame`:** Relocation tables telling the linker which bytes in `.text` and `.eh_frame` need address patching.
- **`.symtab`, `.strtab`, `.shstrtab`:** The symbol table, symbol name strings, and section name strings.
- **`.note.GNU-stack`:** Tells the linker whether this object needs an executable stack (empty here = non-executable stack, a security feature).

---

### 8. Disassemble Machine Code

```bash
objdump -d main.o
```

Disassembles machine code in `.text` into readable assembly instructions.

```asm
main.o:     file format elf64-x86-64


Disassembly of section .text:

0000000000000000 <main>:
   0:   55                      push   %rbp
   1:   48 89 e5                mov    %rsp,%rbp
   4:   48 83 ec 10             sub    $0x10,%rsp
   8:   be 14 00 00 00          mov    $0x14,%esi
   d:   bf 0a 00 00 00          mov    $0xa,%edi
  12:   e8 00 00 00 00          call   17 <main+0x17>
  17:   89 45 fc                mov    %eax,-0x4(%rbp)
  1a:   e8 00 00 00 00          call   1f <main+0x1f>
  1f:   8b 45 fc                mov    -0x4(%rbp),%eax
  22:   89 c6                   mov    %eax,%esi
  24:   48 8d 05 00 00 00 00    lea    0x0(%rip),%rax        # 2b <main+0x2b>
  2b:   48 89 c7                mov    %rax,%rdi
  2e:   b8 00 00 00 00          mov    $0x0,%eax
  33:   e8 00 00 00 00          call   38 <main+0x38>
  38:   8b 05 00 00 00 00       mov    0x0(%rip),%eax        # 3e <main+0x3e>
  3e:   89 c6                   mov    %eax,%esi
  40:   48 8d 05 00 00 00 00    lea    0x0(%rip),%rax        # 47 <main+0x47>
  47:   48 89 c7                mov    %rax,%rdi
  4a:   b8 00 00 00 00          mov    $0x0,%eax
  4f:   e8 00 00 00 00          call   54 <main+0x54>
  54:   8b 05 00 00 00 00       mov    0x0(%rip),%eax        # 5a <main+0x5a>
  5a:   89 c6                   mov    %eax,%esi
  5c:   48 8d 05 00 00 00 00    lea    0x0(%rip),%rax        # 63 <main+0x63>
  63:   48 89 c7                mov    %rax,%rdi
  66:   b8 00 00 00 00          mov    $0x0,%eax
  6b:   e8 00 00 00 00          call   70 <main+0x70>
  70:   b8 00 00 00 00          mov    $0x0,%eax
  75:   c9                      leave
  76:   c3                      ret
```

**What to notice in the disassembly:**
- **Placeholder zeros (`00 00 00 00`):** Look at `12: e8 00 00 00 00 call 17 <main+0x17>`. The `call` opcode (`e8`) uses a 4-byte relative offset, which the assembler left as `00 00 00 00` (so it appears to call the very next instruction at `0x17`). The same happens for `greet` (`0x1a`), `printf` (`0x33`, `0x4f`, `0x6b`), `.rodata` string addresses (`0x24`, `0x40`, `0x5c`), and globals (`0x38`, `0x54`).
- **Why?** When assembling `main.o`, the assembler does not know the final addresses of external functions, `.rodata`, or globals—so it writes zeros as placeholders and records fixup instructions in `.rela.text` (seen in Step 10).
- **Calling convention:** At `0x8` and `0xd`, `0x14` (20) and `0xa` (10) are loaded into `%esi` and `%edi` (the first two argument registers in the System V AMD64 ABI) before calling `add(10, 20)`.

---

### 9. Inspect Symbol Table

```bash
nm main.o
```

```text
                 U add
0000000000000000 D global_initialized
0000000000000000 B global_uninitialized
                 U greet
0000000000000000 T main
                 U printf
```

| Symbol Letter | Meaning |
| --- | --- |
| `T` | Symbol in text section (code) |
| `D` | Symbol in initialized data |
| `B` | Symbol in BSS |
| `U` | Undefined symbol — referenced but not defined in this object |

> **Observation:** `main.o` has `U add` and `U greet`. It knows that it needs those functions, but their implementations aren't in `main.o`. That is precisely one of the problems the linker solves. Also notice `global_initialized`, `global_uninitialized`, and `main` all show `0000000000000000` because each is at offset `0` within its own section (`.data`, `.bss`, `.text`) prior to linking.

---

### 10. Inspect Relocations

```bash
readelf -r main.o
```

```text
Relocation section '.rela.text' at offset 0x290 contains 10 entries:
  Offset          Info           Type           Sym. Value    Sym. Name + Addend
000000000013  000700000004 R_X86_64_PLT32    0000000000000000 add - 4
00000000001b  000800000004 R_X86_64_PLT32    0000000000000000 greet - 4
000000000027  000300000002 R_X86_64_PC32     0000000000000000 .rodata - 4
000000000034  000900000004 R_X86_64_PLT32    0000000000000000 printf - 4
00000000003a  000400000002 R_X86_64_PC32     0000000000000000 global_initialized - 4
000000000043  000300000002 R_X86_64_PC32     0000000000000000 .rodata + 8
000000000050  000900000004 R_X86_64_PLT32    0000000000000000 printf - 4
000000000056  000500000002 R_X86_64_PC32     0000000000000000 global_uninitialized - 4
00000000005f  000300000002 R_X86_64_PC32     0000000000000000 .rodata + 20
00000000006c  000900000004 R_X86_64_PLT32    0000000000000000 printf - 4

Relocation section '.rela.eh_frame' at offset 0x380 contains 1 entry:
  Offset          Info           Type           Sym. Value    Sym. Name + Addend
000000000020  000200000002 R_X86_64_PC32     0000000000000000 .text + 0
```

**Connecting Step 8 and Step 10:**
- Each `Offset` points directly to the 4 placeholder zero bytes in `objdump -d main.o`:
  - `0x00000013` (`add - 4`) is the 4-byte operand right after `e8` at `0x12`.
  - `0x00000027` (`.rodata - 4`) is the 4-byte displacement in `lea 0x0(%rip),%rax` at `0x24` (`0x24` + 3 opcode bytes = `0x27`).
- **Why `- 4`?** On `x86-64`, RIP-relative addressing and `call` offsets are calculated relative to the *next* instruction (which starts 4 bytes after the relocation offset).
- **Relocation types:** `R_X86_64_PLT32` is used for function calls (resolved directly if defined in another `.o`, or routed through a PLT stub if in a shared library like `printf`), while `R_X86_64_PC32` patches PC-relative data references (`.rodata` strings and global variables).

---

## Stage 4: Linking & Executable Inspection

### 11. Link Object Files

```bash
gcc main.o greet.o math_utils.o -o program
```

> **Note:** In Step 3 above, the third object file was named `addition_util.o`, so if you are following from Step 3 directly, use `addition_util.o` in place of `math_utils.o`.

This invokes GCC's linking stage (`ld` via `collect2`), which performs three key jobs:
1. **Symbol resolution:** Matches every `U` symbol against definitions across all object files and libraries:
   - `main.o` → `greet()` (in `greet.o`)
   - `main.o` → `add()` (in `addition_util.o` / `math_utils.o`)
   - `printf()` (linked dynamically against `libc.so.6`)
   *(If a definition is missing, the linker reports `undefined reference`; if two `.o` files define the same global symbol, it reports `multiple definition`.)*
2. **Startup & runtime glue:** Automatically links C runtime startup objects (such as `crt1.o`) that provide `_start`, initialize the C environment, call `main()`, and exit cleanly.
3. **Section merging & relocation:** Merges `.text`, `.rodata`, `.data`, and `.bss` from all inputs, assigns final virtual addresses, and patches every placeholder byte listed in `.rela.text`.

---

### 12. Check Executable File Type

```bash
file program
```

```text
program: ELF 64-bit LSB pie executable, x86-64, version 1 (SYSV), dynamically linked, interpreter /lib64/ld-linux-x86-64.so.2, BuildID[sha1]=df9f8bcdf9b786b15442f61f029c64a51e913a32, for GNU/Linux 3.2.0, not stripped
```

**What changed compared to `main.o`?**
- **`pie executable`:** Instead of `relocatable`, `program` is a Position-Independent Executable, allowing the kernel to randomize its base address in memory (ASLR) as a security mitigation.
- **`dynamically linked` & `interpreter /lib64/ld-linux-x86-64.so.2`:** Standard library functions like `printf` are not copied into `program`. Instead, the kernel launches the dynamic linker (`/lib64/ld-linux-x86-64.so.2`) to load `libc.so.6` and wire up `printf` at runtime.

---

### 13. Run the Program

```bash
./program
```

```text
Hello from greet.c!
Result: 30
Initialized global: 100
Uninitialized global: 0
```

Each line reflects code and data from different places coming together: `greet()` from `greet.o`, `add(10, 20)` from `addition_util.o`, `100` loaded from `.data`, and `0` from the OS-zeroed `.bss` region.

---

### 14. Inspect Executable ELF Header

```bash
readelf -h program
```

```text
ELF Header:
  Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00 
  Class:                             ELF64
  Data:                              2's complement, little endian
  Version:                           1 (current)
  OS/ABI:                            UNIX - System V
  ABI Version:                       0
  Type:                              DYN (Position-Independent Executable file)
  Machine:                           Advanced Micro Devices X86-64
  Version:                           0x1
  Entry point address:               0x1060
  Start of program headers:          64 (bytes into file)
  Start of section headers:          14248 (bytes into file)
  Flags:                             0x0
  Size of this header:               64 (bytes)
  Size of program headers:           56 (bytes)
  Number of program headers:         14
  Size of section headers:           64 (bytes)
  Number of section headers:         31
  Section header string table index: 30
```

**Key differences from `main.o`:**
- **`Type: DYN`:** Modern Linux PIE executables use `ET_DYN` (the same ELF type as shared objects) rather than `ET_EXEC` so they can be relocated to any virtual base address by ASLR.
- **`Entry point address: 0x1060`:** Unlike `0x0` in `main.o`, `program` starts execution at `0x1060`—the start of `.text` (seen in Step 15), where the C runtime's `_start` function lives before calling `main()`.
- **`Number of program headers: 14`:** Program headers are now present because the OS kernel needs them to map the executable into virtual memory.

---

### 15. Inspect Executable Section Headers

```bash
readelf -S program
```

```text
There are 31 section headers, starting at offset 0x37a8:

Section Headers:
  [Nr] Name              Type             Address           Offset
       Size              EntSize          Flags  Link  Info  Align
  [ 0]                   NULL             0000000000000000  00000000
       0000000000000000  0000000000000000           0     0     0
  [ 1] .note.gnu.pr[...] NOTE             0000000000000350  00000350
       0000000000000020  0000000000000000   A       0     0     8
  [ 2] .note.gnu.bu[...] NOTE             0000000000000370  00000370
       0000000000000024  0000000000000000   A       0     0     4
  [ 3] .interp           PROGBITS         0000000000000394  00000394
       000000000000001c  0000000000000000   A       0     0     1
  [ 4] .gnu.hash         GNU_HASH         00000000000003b0  000003b0
       0000000000000024  0000000000000000   A       5     0     8
  [ 5] .dynsym           DYNSYM           00000000000003d8  000003d8
       00000000000000c0  0000000000000018   A       6     1     8
  [ 6] .dynstr           STRTAB           0000000000000498  00000498
       0000000000000094  0000000000000000   A       0     0     1
  [ 7] .gnu.version      VERSYM           000000000000052c  0000052c
       0000000000000010  0000000000000002   A       5     0     2
  [ 8] .gnu.version_r    VERNEED          0000000000000540  00000540
       0000000000000030  0000000000000000   A       6     1     8
  [ 9] .rela.dyn         RELA             0000000000000570  00000570
       00000000000000c0  0000000000000018   A       5     0     8
  [10] .rela.plt         RELA             0000000000000630  00000630
       0000000000000030  0000000000000018  AI       5    24     8
  [11] .init             PROGBITS         0000000000001000  00001000
       0000000000000017  0000000000000000  AX       0     0     4
  [12] .plt              PROGBITS         0000000000001020  00001020
       0000000000000030  0000000000000010  AX       0     0     16
  [13] .plt.got          PROGBITS         0000000000001050  00001050
       0000000000000008  0000000000000008  AX       0     0     8
  [14] .text             PROGBITS         0000000000001060  00001060
       000000000000018a  0000000000000000  AX       0     0     16
  [15] .fini             PROGBITS         00000000000011ec  000011ec
       0000000000000009  0000000000000000  AX       0     0     4
  [16] .rodata           PROGBITS         0000000000002000  00002000
       0000000000000056  0000000000000000   A       0     0     4
  [17] .eh_frame_hdr     PROGBITS         0000000000002058  00002058
       000000000000003c  0000000000000000   A       0     0     4
  [18] .eh_frame         PROGBITS         0000000000002098  00002098
       00000000000000ec  0000000000000000   A       0     0     8
  [19] .note.ABI-tag     NOTE             0000000000002184  00002184
       0000000000000020  0000000000000000   A       0     0     4
  [20] .init_array       INIT_ARRAY       0000000000003dd0  00002dd0
       0000000000000008  0000000000000008  WA       0     0     8
  [21] .fini_array       FINI_ARRAY       0000000000003dd8  00002dd8
       0000000000000008  0000000000000008  WA       0     0     8
  [22] .dynamic          DYNAMIC          0000000000003de0  00002de0
       00000000000001e0  0000000000000010  WA       6     0     8
  [23] .got              PROGBITS         0000000000003fc0  00002fc0
       0000000000000028  0000000000000008  WA       0     0     8
  [24] .got.plt          PROGBITS         0000000000003fe8  00002fe8
       0000000000000028  0000000000000008  WA       0     0     8
  [25] .data             PROGBITS         0000000000004010  00003010
       0000000000000014  0000000000000000  WA       0     0     8
  [26] .bss              NOBITS           0000000000004024  00003024
       000000000000000c  0000000000000000  WA       0     0     4
  [27] .comment          PROGBITS         0000000000000000  00003024
       000000000000001f  0000000000000001  MS       0     0     1
  [28] .symtab           SYMTAB           0000000000000000  00003048
       0000000000000408  0000000000000018          29    20     8
  [29] .strtab           STRTAB           0000000000000000  00003450
       0000000000000237  0000000000000000           0     0     1
  [30] .shstrtab         STRTAB           0000000000000000  00003687
       000000000000011a  0000000000000000           0     0     1
Key to Flags:
  W (write), A (alloc), X (execute), M (merge), S (strings), I (info),
  L (link order), O (extra OS processing required), G (group), T (TLS),
  C (compressed), x (unknown), o (OS specific), E (exclude),
  D (mbind), l (large), p (processor specific)
```

**Why did sections grow from 13 to 31?**
- **Assigned addresses & merged sizes:** `.text` (`0x1060`, size `0x18a`), `.rodata` (`0x2000`), `.data` (`0x4010`), and `.bss` (`0x4024`, size `0xc`) now have non-zero virtual addresses and combine contents from all three object files plus C runtime startup code.
- **Dynamic linking sections:** `.interp` (path to `ld-linux-x86-64.so.2`), `.dynsym`/`.dynstr`/`.gnu.hash` (symbols exported/imported at runtime), `.dynamic` (runtime linker metadata), and `.plt`/`.got`/`.got.plt`/`.rela.plt` (the Procedure Linkage Table and Global Offset Table used to resolve `printf` inside `libc.so.6` at runtime).
- **Initialization & teardown:** `.init`, `.fini`, `.init_array`, and `.fini_array` run setup and cleanup hooks before and after `main()`.
- **Notice `.rela.text` is gone:** Static relocations between `main.o`, `greet.o`, and `addition_util.o` were already resolved by the linker; only dynamic relocations (`.rela.dyn`, `.rela.plt`) remain for runtime.

---

### 16. Inspect Program Headers (Segments)

```bash
readelf -l program
```

```text
Elf file type is DYN (Position-Independent Executable file)
Entry point 0x1060
There are 14 program headers, starting at offset 64

Program Headers:
  Type           Offset             VirtAddr           PhysAddr
                 FileSiz            MemSiz              Flags  Align
  PHDR           0x0000000000000040 0x0000000000000040 0x0000000000000040
                 0x0000000000000310 0x0000000000000310  R      0x8
  INTERP         0x0000000000000394 0x0000000000000394 0x0000000000000394
                 0x000000000000001c 0x000000000000001c  R      0x1
      [Requesting program interpreter: /lib64/ld-linux-x86-64.so.2]
  LOAD           0x0000000000000000 0x0000000000000000 0x0000000000000000
                 0x0000000000000660 0x0000000000000660  R      0x1000
  LOAD           0x0000000000001000 0x0000000000001000 0x0000000000001000
                 0x00000000000001f5 0x00000000000001f5  R E    0x1000
  LOAD           0x0000000000002000 0x0000000000002000 0x0000000000002000
                 0x00000000000001a4 0x00000000000001a4  R      0x1000
  LOAD           0x0000000000002dd0 0x0000000000003dd0 0x0000000000003dd0
                 0x0000000000000254 0x0000000000000260  RW     0x1000
  DYNAMIC        0x0000000000002de0 0x0000000000003de0 0x0000000000003de0
                 0x00000000000001e0 0x00000000000001e0  RW     0x8
  NOTE           0x0000000000000350 0x0000000000000350 0x0000000000000350
                 0x0000000000000020 0x0000000000000020  R      0x8
  NOTE           0x0000000000000370 0x0000000000000370 0x0000000000000370
                 0x0000000000000024 0x0000000000000024  R      0x4
  NOTE           0x0000000000002184 0x0000000000002184 0x0000000000002184
                 0x0000000000000020 0x0000000000000020  R      0x4
  GNU_PROPERTY   0x0000000000000350 0x0000000000000350 0x0000000000000350
                 0x0000000000000020 0x0000000000000020  R      0x8
  GNU_EH_FRAME   0x0000000000002058 0x0000000000002058 0x0000000000002058
                 0x000000000000003c 0x000000000000003c  R      0x4
  GNU_STACK      0x0000000000000000 0x0000000000000000 0x0000000000000000
                 0x0000000000000000 0x0000000000000000  RW     0x10
  GNU_RELRO      0x0000000000002dd0 0x0000000000003dd0 0x0000000000003dd0
                 0x0000000000000230 0x0000000000000230  R      0x1

 Section to Segment mapping:
  Segment Sections...
   00     
   01     .interp 
   02     .note.gnu.property .note.gnu.build-id .interp .gnu.hash .dynsym .dynstr .gnu.version .gnu.version_r .rela.dyn .rela.plt 
   03     .init .plt .plt.got .text .fini 
   04     .rodata .eh_frame_hdr .eh_frame .note.ABI-tag 
   05     .init_array .fini_array .dynamic .got .got.plt .data .bss 
   06     .dynamic 
   07     .note.gnu.property 
   08     .note.gnu.build-id 
   09     .note.ABI-tag 
   10     .note.gnu.property 
   11     .eh_frame_hdr 
   12     
   13     .init_array .fini_array .dynamic .got 
```

**Sections vs. segments:**
- **Sections** (`.text`, `.data`, `.bss`) primarily organize file contents for linking, analysis, and debugging.
- **Segments** (such as `LOAD`) describe how portions of the executable are mapped into virtual memory by the OS loader; multiple sections with compatible permissions are grouped into a single segment.
- **Memory permissions (W^X):** Notice the four `LOAD` segments separate read-only headers (`R`), executable code (`R E` for `.text`/`.plt`), read-only data (`R` for `.rodata`), and writable data (`RW` for `.data`/`.bss`). Code is never writable, and data/stack (`GNU_STACK` is `RW`, not `RWE`) is never executable.
- **Why `MemSiz` > `FileSiz` in Segment 05:** `FileSiz` is `0x254` while `MemSiz` is `0x260`—a difference of `0xc` (12 bytes), which is the exact size of `.bss` in Step 15! The OS maps the file bytes and allocates 12 extra zeroed bytes in memory for `.bss`.
- **`GNU_RELRO`:** Tells the dynamic linker to mark `.init_array`, `.fini_array`, `.dynamic`, and `.got` read-only after startup relocations finish, protecting them from memory-corruption overwrites.

---

### 17. View Shared Library Dependencies

```bash
ldd program
```

```text
        linux-vdso.so.1 (0x000072c73eb8d000)
        libc.so.6 => /lib/x86_64-linux-gnu/libc.so.6 (0x000072c73e989000)
        /lib64/ld-linux-x86-64.so.2 (0x000072c73eb8f000)
```

Displays the shared-library dependencies of a dynamically linked executable:
- **`linux-vdso.so.1`:** A virtual shared library injected into memory by the Linux kernel to speed up certain system calls without a full kernel context switch.
- **`libc.so.6`:** The GNU C standard library (`glibc`), which provides `printf()` and core runtime functions.
- **`/lib64/ld-linux-x86-64.so.2`:** The dynamic linker/loader that loads `libc.so.6` and resolves dynamic symbols before transferring control to `_start`.

---

### 18. Inspect Dynamic Linking Metadata

```bash
readelf -d program
```

```text
Dynamic section at offset 0x2de0 contains 26 entries:
  Tag        Type                         Name/Value
 0x0000000000000001 (NEEDED)             Shared library: [libc.so.6]
 0x000000000000000c (INIT)               0x1000
 0x000000000000000d (FINI)               0x11ec
 0x0000000000000019 (INIT_ARRAY)         0x3dd0
 0x000000000000001b (INIT_ARRAYSZ)       8 (bytes)
 0x000000000000001a (FINI_ARRAY)         0x3dd8
 0x000000000000001c (FINI_ARRAYSZ)       8 (bytes)
 0x000000006ffffef5 (GNU_HASH)           0x3b0
 0x0000000000000005 (STRTAB)             0x498
 0x0000000000000006 (SYMTAB)             0x3d8
 0x000000000000000a (STRSZ)              148 (bytes)
 0x000000000000000b (SYMENT)             24 (bytes)
 0x0000000000000015 (DEBUG)              0x0
 0x0000000000000003 (PLTGOT)             0x3fe8
 0x0000000000000002 (PLTRELSZ)           48 (bytes)
 0x0000000000000014 (PLTREL)             RELA
 0x0000000000000017 (JMPREL)             0x630
 0x0000000000000007 (RELA)               0x570
 0x0000000000000008 (RELASZ)             192 (bytes)
 0x0000000000000009 (RELAENT)            24 (bytes)
 0x000000006ffffffb (FLAGS_1)            Flags: PIE
 0x000000006ffffffe (VERNEED)            0x540
 0x000000006fffffff (VERNEEDNUM)         1
 0x000000006ffffff0 (VERSYM)             0x52c
 0x000000006ffffff9 (RELACOUNT)          3
 0x0000000000000000 (NULL)               0x0
```

While `ldd` gives a high-level list of shared libraries, `readelf -d` shows the actual `.dynamic` table that `/lib64/ld-linux-x86-64.so.2` reads at startup:
- **`NEEDED`:** Explicitly lists `libc.so.6` as a required shared library.
- **`PLTGOT` / `JMPREL` / `RELA`:** Point to the `.got.plt` (`0x3fe8`), `.rela.plt` (`0x630`), and `.rela.dyn` (`0x570`) tables so the dynamic linker can resolve `printf()` and PIE addresses at load time or on first call (lazy binding).
- **`INIT` / `FINI` & `*_ARRAY`:** Tell the dynamic linker which initialization and cleanup functions to run before `main()` and after `main()` returns.
- **`FLAGS_1: Flags: PIE`:** Marks the binary as a Position-Independent Executable.

---

## Questions & Answers

**What does `-E` mean?**
`-E` tells GCC to stop right after the preprocessing stage instead of compiling, assembling, or linking. It outputs the expanded C source with `#include` headers inserted, macros substituted, and comments removed.

**How does the compiler generate assembly code? Does it generate it from `.i` files or `.c` files, and what is the flow like?**
The compiler generates assembly from the preprocessed `.i` file, not directly from the raw `.c` file. The pipeline flows as `.c` → (Preprocessor, `-E`) → `.i` → (Compiler, `-S`) → `.s` → (Assembler, `-c`) → `.o` → (Linker) → executable, where the compiler parses `.i` into an AST/IR, optimizes it, and emits CPU-specific assembly.

**Why do `gcc -E greet.c -o greet.i` and `gcc -E addition_util.c -o addition_util.i` produce those files?**
`gcc -E` preprocesses each `.c` file independently into its own translation unit containing its source, expanded headers, and `#` line markers for diagnostics. `greet.i` becomes large because `greet.c` includes `<stdio.h>`, whereas `addition_util.i` stays tiny because `addition_util.c` only includes `"addition_util.h"`.

---

## Environment: Running GCC in Linux

```bash
gcc -v
```

```text
Using built-in specs.
COLLECT_GCC=gcc
COLLECT_LTO_WRAPPER=/usr/libexec/gcc/x86_64-linux-gnu/14/lto-wrapper
OFFLOAD_TARGET_NAMES=nvptx-none:amdgcn-amdhsa
OFFLOAD_TARGET_DEFAULT=1
Target: x86_64-linux-gnu
Configured with: ../src/configure -v --with-pkgversion='Debian 14.2.0-19' --with-bugurl=file:///usr/share/doc/gcc-14/README.Bugs --enable-languages=c,ada,c++,go,d,fortran,objc,obj-c++,m2,rust --prefix=/usr --with-gcc-major-version-only --program-suffix=-14 --program-prefix=x86_64-linux-gnu- --enable-shared --enable-linker-build-id --libexecdir=/usr/libexec --without-included-gettext --enable-threads=posix --libdir=/usr/lib --enable-nls --enable-bootstrap --enable-clocale=gnu --enable-libstdcxx-debug --enable-libstdcxx-time=yes --with-default-libstdcxx-abi=new --enable-libstdcxx-backtrace --enable-gnu-unique-object --disable-vtable-verify --enable-plugin --enable-default-pie --with-system-zlib --enable-libphobos-checking=release --with-target-system-zlib=auto --enable-objc-gc=auto --enable-multiarch --disable-werror --enable-cet --with-arch-32=i686 --with-abi=m64 --with-multilib-list=m32,m64,mx32 --enable-multilib --with-tune=generic --enable-offload-targets=nvptx-none=/build/reproducible-path/gcc-14-14.2.0/debian/tmp-nvptx/usr,amdgcn-amdhsa=/build/reproducible-path/gcc-14-14.2.0/debian/tmp-gcn/usr --enable-offload-defaulted --without-cuda-driver --enable-checking=release --build=x86_64-linux-gnu --host=x86_64-linux-gnu --target=x86_64-linux-gnu --with-build-config=bootstrap-lto-lean --enable-link-serialization=3
Thread model: posix
Supported LTO compression algorithms: zlib zstd
gcc version 14.2.0 (Debian 14.2.0-19)
```

Notice `--enable-default-pie` and `Target: x86_64-linux-gnu` in the GCC build configuration—that is why `gcc` produced an `x86-64` Position-Independent Executable (`DYN`) in Steps 12 and 14 by default without explicitly passing `-pie`.
