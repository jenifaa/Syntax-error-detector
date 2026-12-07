#ifndef ERROR_H
#define ERROR_H

#include <stdio.h>

#ifdef __cplusplus
extern "C" {
#endif

#define ERR_LEXICAL  0
#define ERR_SYNTAX   1
#define ERR_SEMANTIC 2

#define TYPE_ERROR  0
#define TYPE_INT    1
#define TYPE_FLOAT  2
#define TYPE_STRING 3

void set_report_file(FILE *file);
void report_error(int category, int line, const char *description, const char *token);
void print_error_summary(void);

int get_lexical_errors(void);
int get_syntax_errors(void);
int get_semantic_errors(void);
int get_total_errors(void);

#ifdef __cplusplus
}
#endif

#endif
