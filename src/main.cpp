#include <cstdio>
#include <cstring>
#include <iostream>

#include "error.h"

extern int yyparse();
extern FILE *yyin;

static void print_usage(const char *program_name) {
    std::cerr << "Usage: " << program_name << " <input-file>\n";
    std::cerr << "Example: compiler.exe src/input.txt\n";
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        print_usage(argv[0]);
        return 1;
    }

    yyin = fopen(argv[1], "r");
    if (!yyin) {
        std::cerr << "Error: Cannot open input file '" << argv[1] << "'.\n";
        return 1;
    }

    FILE *report = fopen("output/output.txt", "w");
    if (!report) {
        /* If the output folder is missing, still analyze and print to the screen. */
        std::cerr << "Warning: Cannot write output/output.txt. Printing to the screen only.\n";
    }
    set_report_file(report);

    std::cout << "Analyzing file: " << argv[1] << "\n\n";
    if (report) {
        fprintf(report, "Analyzing file: %s\n\n", argv[1]);
    }

    yyparse();

    print_error_summary();

    fclose(yyin);
    if (report) {
        fclose(report);
        set_report_file(NULL);
    }

    if (get_total_errors() > 0) {
        return 1;
    }
    return 0;
}
