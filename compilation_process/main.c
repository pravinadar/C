#include <stdio.h>
#include "greet.h"
#include "addition_util.h"

int global_initialized = 100;
int global_uninitialized;

int main(void) {
    int result = add(10, 20);

    greet();

    printf("Result: %d\n", result);
    printf("Initialized global: %d\n", global_initialized);
    printf("Uninitialized global: %d\n", global_uninitialized);

    return 0;
}