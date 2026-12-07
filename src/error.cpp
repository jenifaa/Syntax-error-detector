#include "error.h"

#include <stdio.h>
#include <string.h>

int lexical_errors = 0;
int syntax_errors = 0;
int semantic_errors = 0;

static FILE *report_file = NULL;

static int last_category = -1;
static int last_line = -1;
static char last_description[256];
static char last_token[128];

void set_report_file(FILE *file) {
    report_file = file;
}

static void write_line(const char *text) {
    fputs(text, stdout);
    fflush(stdout);
    if (report_file != NULL) {
        fputs(text, report_file);
        fflush(report_file);
    }
}

static const char *category_name(int category) {
    if (category == ERR_LEXICAL) return "LEXICAL ERROR";
    if (category == ERR_SYNTAX) return "SYNTAX ERROR";
    return "SEMANTIC ERROR";
}

static const char *suggestion_for(int category, const char *description) {
    if (strstr(description, "Invalid character") != NULL) {
        return "Remove this character or replace it with a valid operator, name, or number.";
    }
    if (strstr(description, "Invalid identifier") != NULL) {
        return "Start the name with a letter or underscore. Digits cannot be the first character.";
    }
    if (strstr(description, "numeric") != NULL || strstr(description, "Unterminated string") != NULL) {
        if (strstr(description, "Unterminated string") != NULL) {
            return "Close the string with a matching double quote on the same line.";
        }
        return "Write the number with at most one decimal point, such as 12 or 12.5.";
    }
    if (strstr(description, "Missing semicolon") != NULL) {
        return "Add ';' at the end of the statement.";
    }
    if (strstr(description, "closing parenthesis") != NULL) {
        return "Add the missing ')' so every '(' is closed.";
    }
    if (strstr(description, "opening parenthesis") != NULL) {
        return "Add '(' after if, while, or print.";
    }
    if (strstr(description, "closing brace") != NULL) {
        return "Add the missing '}' to close the block.";
    }
    if (strstr(description, "opening brace") != NULL) {
        return "Add '{' to begin the block or function body.";
    }
    if (strstr(description, "assignment operator") != NULL) {
        return "Put '=' between the name and the value, for example age = 10;";
    }
    if (strstr(description, "Missing operand") != NULL || strstr(description, "invalid expression") != NULL) {
        return "Put a name or a number on both sides of the operator.";
    }
    if (strstr(description, "Invalid variable declaration") != NULL) {
        return "Use the form int name; or int name = value;";
    }
    if (strstr(description, "end of file") != NULL) {
        return "Finish the last statement and close any open parenthesis or brace.";
    }
    if (strstr(description, "Else without") != NULL) {
        return "Attach else to an earlier if, or remove the extra else.";
    }
    if (strstr(description, "undeclared") != NULL) {
        return "Declare the variable before it is used, for example int name;";
    }
    if (strstr(description, "Duplicate") != NULL) {
        return "Keep one declaration in this scope, or choose a different name.";
    }
    if (strstr(description, "Type mismatch") != NULL || strstr(description, "incompatible") != NULL) {
        return "Use the same type on both sides, or change the variable's declared type.";
    }
    if (strstr(description, "Division by zero") != NULL) {
        return "Change the divisor so it is not the constant 0.";
    }
    if (strstr(description, "outside a function") != NULL) {
        return "Move return inside a function body, for example int main() { return 0; }";
    }
    if (strstr(description, "value is required") != NULL) {
        return "Return a value whose type matches the function, for example return 0;";
    }
    if (category == ERR_LEXICAL) {
        return "Replace the invalid token with one this language accepts.";
    }
    if (category == ERR_SYNTAX) {
        return "Check the statement shape: type, name, expression, and ending semicolon.";
    }
    return "Check the name, its type, and the scope where it is used.";
}

static void clean_field(char *text) {
    char *read;
    char *write;
    for (read = text, write = text; *read != '\0'; read++) {
        unsigned char c = (unsigned char)*read;
        if (c == '\n' || c == '\r' || c == '\t') {
            *write++ = ' ';
        } else if (c == '|') {
            *write++ = '/';
        } else {
            *write++ = (char)c;
        }
    }
    *write = '\0';
}

void report_error(int category, int line, const char *description, const char *token) {
    char desc_buf[480];
    char token_buf[80];
    char buffer[1024];
    const char *fix;
    int written;

    if (line < 1) line = 1;
    if (description == NULL || description[0] == '\0') description = "Unknown error";

    snprintf(desc_buf, sizeof(desc_buf), "%s", description);
    clean_field(desc_buf);

    token_buf[0] = '\0';
    if (token != NULL && token[0] != '\0') {
        snprintf(token_buf, sizeof(token_buf), "%s", token);
        clean_field(token_buf);
    }

    if (category == last_category &&
        line == last_line &&
        strcmp(desc_buf, last_description) == 0 &&
        strcmp(token_buf, last_token) == 0) {
        return;
    }

    last_category = category;
    last_line = line;
    snprintf(last_description, sizeof(last_description), "%s", desc_buf);
    snprintf(last_token, sizeof(last_token), "%s", token_buf);

    if (category == ERR_LEXICAL) lexical_errors++;
    else if (category == ERR_SYNTAX) syntax_errors++;
    else semantic_errors++;

    fix = suggestion_for(category, desc_buf);
    if (token_buf[0] != '\0') {
        written = snprintf(buffer, sizeof(buffer),
                           "[%s] Line %d: %s || token: %s || fix: %s\n",
                           category_name(category), line, desc_buf, token_buf, fix);
    } else {
        written = snprintf(buffer, sizeof(buffer),
                           "[%s] Line %d: %s || fix: %s\n",
                           category_name(category), line, desc_buf, fix);
    }
    if (written < 0) return;
    write_line(buffer);
}

void print_error_summary(void) {
    int total = lexical_errors + syntax_errors + semantic_errors;
    char buffer[256];

    write_line("\n");
    write_line("========================================\n");
    write_line("       COMPILER ERROR DETECTOR\n");
    write_line("========================================\n");
    write_line("\n");

    snprintf(buffer, sizeof(buffer), "LEXICAL ERRORS   : %d\n", lexical_errors);
    write_line(buffer);
    snprintf(buffer, sizeof(buffer), "SYNTAX ERRORS    : %d\n", syntax_errors);
    write_line(buffer);
    snprintf(buffer, sizeof(buffer), "SEMANTIC ERRORS  : %d\n", semantic_errors);
    write_line(buffer);
    write_line("----------------------------------------\n");
    snprintf(buffer, sizeof(buffer), "TOTAL ERRORS     : %d\n", total);
    write_line(buffer);
    write_line("========================================\n");
    write_line("\n");

    if (total == 0) write_line("Program is valid. No errors found!\n");
    else write_line("Program analysis completed with errors.\n");
}

int get_lexical_errors(void) { return lexical_errors; }
int get_syntax_errors(void) { return syntax_errors; }
int get_semantic_errors(void) { return semantic_errors; }
int get_total_errors(void) { return lexical_errors + syntax_errors + semantic_errors; }
