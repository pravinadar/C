### **1. What is library code?**

**Library code = pre-written, reusable code created to perform common tasks.**

Instead of writing everything yourself, you use functions that someone has already implemented.

For example, when you write:

```
#include <stdio.h>

int main(void) {
    printf("Hello\n");
    return 0;
}
```

- `printf()` is a function provided by the C standard library.
- Its implementation (the actual code that performs formatted output) is library code.
- Your program calls it rather than implementing formatted output from scratch.

**During linking: the linker may incorporate the relevant library code into your executable (static linking) or arrange for it to be provided through a shared library at runtime (dynamic linking).**

### **2. What is ELF?**

**ELF = Executable and Linkable Format.**

It's the standard binary file format used by Linux for executables, object files, shared libraries, etc.

Think of ELF as the structure or blueprint that tells Linux how a compiled binary is organized.

| ELF file type      | Purpose                                   |
| ------------------ | ----------------------------------------- |
| `.o` (object file) | Contains compiled code that can be linked |
| Executable         | Contains a program that can be executed   |
| `.so`              | Shared library, used by multiple programs |

An ELF file contains things such as:

- Machine code — instructions for the CPU.
- Sections — `.text`, `.data`, `.bss`, etc.
- Symbols — information about functions and variables.
- Relocation information — information used to adjust addresses during linking/loading.
- Program headers — describe segments the loader uses to load the program into memory.

Connection to what you just learned:

`main.c` → `main.o` → `program`

- `main.o` is typically an ELF relocatable object file.
- `program` is typically an ELF executable on Linux.
- Linux understands ELF and uses it as part of loading your program into memory for execution.

You can inspect ELF files using:

```
readelf -h program
```


### **3. What are **`.text`**,&#x20;**`.data`**&#x20;and&#x20;**`.bss`**?**

**They are sections inside an object file (**`.o`**) that organize different kinds of program content.**

Think of an `.o` file as a container, and these sections as compartments inside it.

```
int global_init = 10;   // .data
int global_uninit;      // .bss

int main(void) {        // .text
    int x = 5;
    return 0;
}
```

| Section | What it stores                                                                  | Example                   |
| ------- | ------------------------------------------------------------------------------- | ------------------------- |
| `.text` | Machine instructions (compiled code)                                            | Instructions for `main()` |
| `.data` | Global/static variables explicitly initialized with non-zero values (typically) | `global_init = 10`        |
| `.bss`  | Global/static variables that are uninitialized or initialized to zero           | `global_uninit`           |

These are technically sections in an object file.

### **4. What does "organizes code into relocatable sections" mean?**

When the compiler compiles your C code, it converts it into machine code and organizes the resulting content into sections inside an object file.

![alt text](image.png)

**Why relocatable?**

When the compiler creates `main.o`, it doesn't necessarily know the final memory addresses where its code and variables will reside.

So it creates code and data that can be adjusted and placed at appropriate addresses later.

### **5. How are&#x20;**`.o`**&#x20;files linked?**

Imagine you have two C files.

`main.c`

```c
void greet(void);

int main(void) {
    greet();
    return 0;
}
```

`greet.c`

```c
#include <stdio.h>

void greet(void) {
    printf("Hello!\n");
}
```

#### **Step 1: Compile each file independently**

```
gcc -c main.c -o main.o
gcc -c greet.c -o greet.o
```

![alt text](image-1.png)

At this point:

- `main.o` knows that it needs a function called `greet()`.
- But `main.o` doesn't yet contain `greet()`'s implementation.
- `greet.o` contains the actual implementation.

#### **Step 2: Link them together**

```
gcc main.o greet.o -o program
```

![alt text](image-2.png)

The linker:

1. Finds the implementation of `greet()` in `greet.o` that `main.o` needs.
2. Connects the reference to the actual function.
3. Adjusts addresses/references through relocation where necessary.
4. Produces the final executable.

The key idea: You can compile individual C files independently into `.o` files, and the linker combines them into a program, resolving references between them.

This is what makes large C projects possible — hundreds or thousands of source files can be compiled separately and linked together.