#ifndef CALC_H
#define CALC_H

#include <stdbool.h>

enum { INPUT_LIMIT = 512, DEPTH_LIMIT = 48, DISPLAY_SIZE = 32 };

/* Zero initialization starts in degrees with no previous answer. */
typedef struct {
    bool radians;
    bool committed;
    bool has_answer;
    double answer;
} Calculator;

typedef enum { INSERT, RESTART, CONTINUE } Start;

/* Borrows a NUL-terminated expression. Returns a static error or NULL. */
const char *calculate(Calculator *calc, const char *expression);
Start start_input(const Calculator *calc, const char *text, bool at_end);
void format_result(double result, char output[DISPLAY_SIZE]);

#endif
