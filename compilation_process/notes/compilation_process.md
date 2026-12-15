In C programming, the compilation process transforms human-readable source code into executable binary machine instructions. 

This process is typically understood from two perspectives: the **conceptual translation phases** defined by the C standard, and the **practical four-stage build pipeline** implemented by modern compilers (such as GCC, Clang, and MSVC).

---

### 1. The Practical Four-Stage Toolchain Pipeline

When you invoke a compiler driver (e.g. `cc` or `gcc`), it coordinates several underlying tools across four primary stages:

```
 Source Code (.c / .h)
          │
          ▼
   1. Preprocessing  ────────►  Expanded Source (.i)
          │
          ▼
   2. Compilation    ────────►  Assembly Code (.s)
          │
          ▼
   3. Assembly       ────────►  Object Code (.o / .obj)
          │
          ▼
   4. Linking        ────────►  Executable (e.g. a.out / ELF / .exe)
```

#### Stage 1: Preprocessing
The preprocessor runs before semantic translation, operating on text and tokens with no deep understanding of C types, variables, or functions:
* **Header Inclusion**: Resolves `#include` directives by copying the full contents of header files into the source file.
* **Macro Expansion**: Expands object-like and function-like macros defined via `#define` and evaluates macro operators such as stringizing (`#`) and token-pasting (`##`).
* **Conditional Compilation**: Evaluates directives such as `#if`, `#ifdef`, `#ifndef`, `#elif`, and `#endif` to include or discard code blocks based on defined macros.
* **Comment Stripping**: Removes single-line (`//`) and multi-line (`/* ... */`) comments, treating them as whitespace.
* **Output**: Produces a preprocessed **translation unit** (frequently saved with a `.i` extension when inspected using `gcc -E`).

#### Stage 2: Compilation (Proper)
The compiler translates the preprocessed translation unit into assembly code:
* **Syntax & Semantic Analysis**: Parses tokens to verify conformance to C grammar rules, checks types, variable declarations, and scopes.
* **Optimisation**: Compilers analyse control and data flow, eliminating redundant code or reordering instructions for execution efficiency.
* **Output**: Generates target-specific **assembly language code** (viewable with a `.s` file extension via `gcc -S`).

#### Stage 3: Assembly
The assembler converts human-readable assembly instructions into raw machine code:
* Translates mnemonics into architecture-specific binary machine-language instructions.
* Organises code into relocatable sections:
  * **Text segment**: The executable machine instructions.
  * **Data segment**: Initialised global and static variables.
  * **BSS segment**: Uninitialised global and static variables (recorded by location/size and zeroed out at load time).
* **Output**: Produces relocatable **object files** (typically `.o` on Unix/Linux or `.obj` on Windows, created via `cc -c`) containing machine code and symbol/relocation tables.

#### Stage 4: Linking
The linker (such as `ld`) takes one or more object files along with required libraries and combines them into a runnable program image:
* **Symbol Resolution**: Matches external references and function calls (such as `printf` or custom module functions) across translation units to their actual definitions.
* **Relocation**: Assigns final memory addresses to symbols and adjusts instructions to point to the correct locations.
* **Library Integration**:
  * **Static Linking**: Extracts and copies the required object modules from archive files (`.a` / `.lib`) directly into the final executable.
  * **Dynamic Linking**: Leaves a record (e.g. `DT_NEEDED` entries in ELF) of dependent shared libraries (`.so` / `.dll`), which are resolved and loaded at runtime by the dynamic linker (such as `ld-linux.so`).
* **Entry Point**: Configures the program startup routine, which receives command-line arguments and environment variables from the kernel before calling `main()`.
* **Output**: Produces the final binary executable (such as `a.out` or named via `-o`) or shared library.

---

### 2. ISO C Translation Phases

Under the ISO C standard, the compilation model is conceptually divided into **eight formal translation phases**:

| Phase | Description |
| :--- | :--- |
| **Phase 1** | **Character Mapping**: Physical source characters are mapped to the source character set, and trigraph sequences are replaced by their single-character equivalents. |
| **Phase 2** | **Line Splicing**: Backslash-newline (`\`) combinations are deleted to splice continuation lines together. |
| **Phase 3** | **Tokenisation**: Source is broken down into preprocessing tokens and whitespace sequences; comments are replaced by a single space character. |
| **Phase 4** | **Preprocessing**: Preprocessing directives are executed, macros are expanded, and `#include` files are recursively processed. |
| **Phase 5** | **Character Set Mapping**: Source character and escape sequences in character constants and string literals are converted to execution character set members. |
| **Phase 6** | **String Concatenation**: Adjacent string literals are concatenated into single strings. |
| **Phase 7** | **Translation**: Syntactic and semantic analysis is performed, translating the tokens into assembly/object code. |
| **Phase 8** | **Linkage**: External identifier references and libraries are resolved across translation units to form the complete program image. |

