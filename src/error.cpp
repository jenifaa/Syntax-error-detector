// #include "error.h"

// #include <stdio.h>
// #include <string.h>

// int lexical_errors = 0;
// int syntax_errors = 0;
// int semantic_errors = 0;

// static FILE *report_file = NULL;

// /* Used to skip the same error printed twice in a row during recovery. */
// static int last_category = -1;
// static int last_line = -1;
// static char last_description[256];
// static char last_token[128];

// void set_report_file(FILE *file) {
//     report_file = file;
// }

// static void write_line(const char *text) {
//     printf("%s", text);
//     if (report_file != NULL) {
//         fprintf(report_file, "%s", text);
//         fflush(report_file);
//     }
// }

// static const char *category_name(int category) {
//     if (category == ERR_LEXICAL) {
//         return "LEXICAL ERROR";
//     }
//     if (category == ERR_SYNTAX) {
//         return "SYNTAX ERROR";
//     }
//     return "SEMANTIC ERROR";
// }

// void report_error(int category, int line, const char *description, const char *token) {
//     const char *safe_description = description ? description : "Unknown error";
//     const char *safe_token = (token && token[0] != '\0') ? token : "";

//     /* Avoid printing the exact same error twice (common during Bison recovery). */
//     if (category == last_category &&
//         line == last_line &&
//         strcmp(safe_description, last_description) == 0 &&
//         strcmp(safe_token, last_token) == 0) {
//         return;
//     }

//     last_category = category;
//     last_line = line;
//     strncpy(last_description, safe_description, sizeof(last_description) - 1);
//     last_description[sizeof(last_description) - 1] = '\0';
//     strncpy(last_token, safe_token, sizeof(last_token) - 1);
//     last_token[sizeof(last_token) - 1] = '\0';

//     if (category == ERR_LEXICAL) {
//         lexical_errors++;
//     } else if (category == ERR_SYNTAX) {
//         syntax_errors++;
//     } else {
//         semantic_errors++;
//     }

//     char buffer[512];
//     if (safe_token[0] != '\0') {
//         sprintf(buffer,
//                 "[%s] Line %d: %s (token: %s)\n",
//                 category_name(category),
//                 line,
//                 safe_description,
//                 safe_token);
//     } else {
//         sprintf(buffer,
//                 "[%s] Line %d: %s\n",
//                 category_name(category),
//                 line,
//                 safe_description);
//     }
//     write_line(buffer);
// }

// void print_error_summary(void) {
//     int total = lexical_errors + syntax_errors + semantic_errors;
//     char buffer[256];

//     write_line("\n");
//     write_line("========================================\n");
//     write_line("       COMPILER ERROR DETECTOR\n");
//     write_line("========================================\n");
//     write_line("\n");

//     sprintf(buffer, "LEXICAL ERRORS   : %d\n", lexical_errors);
//     write_line(buffer);
//     sprintf(buffer, "SYNTAX ERRORS    : %d\n", syntax_errors);
//     write_line(buffer);
//     sprintf(buffer, "SEMANTIC ERRORS  : %d\n", semantic_errors);
//     write_line(buffer);
//     write_line("----------------------------------------\n");
//     sprintf(buffer, "TOTAL ERRORS     : %d\n", total);
//     write_line(buffer);
//     write_line("========================================\n");
//     write_line("\n");

//     if (total == 0) {
//         write_line("Program is valid. No errors found!\n");
//     } else {
//         write_line("Program analysis completed with errors.\n");
//     }
// }

// int get_lexical_errors(void) {
//     return lexical_errors;
// }

// int get_syntax_errors(void) {
//     return syntax_errors;
// }

// int get_semantic_errors(void) {
//     return semantic_errors;
// }

// int get_total_errors(void) {
//     return lexical_errors + syntax_errors + semantic_errors;
// }


#include <vector>
#include <string>

static bool json_mode = false;
struct Diag { int cat, line; std::string desc, tok; };
static std::vector<Diag> diags;

void set_json_mode(bool on) { json_mode = on; }

static std::string esc(const std::string &s) {
    std::string o;
    for (char c : s) {
        if (c == '"' || c == '\\') o += '\\';
        if (c == '\n') { o += "\\n"; continue; }
        o += c;
    }
    return o;
}