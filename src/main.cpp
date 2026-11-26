
#include <iostream>
#include <cstdio>

extern int yyparse();
extern FILE *yyin;

extern int lexical_errors;
extern int syntax_errors;
extern int semantic_errors;

int main(int argc, char *argv[]) {

    if (argc < 2) {
        std::cout << "Usage: compiler.exe input.txt\n";
        return 1;
    }

    yyin = fopen(argv[1], "r");

    if (!yyin) {
        std::cerr << "Error: Cannot open input file.\n";
        return 1;
    }

    std::cout << "\n";
    std::cout << "====================================\n";
    std::cout << "      COMPILER ERROR DETECTOR\n";
    std::cout << "====================================\n";

    yyparse();

    fclose(yyin);

    int total_errors =
        lexical_errors + syntax_errors + semantic_errors;

    std::cout << "\n";
    std::cout << "====================================\n";
    std::cout << "             ERROR REPORT\n";
    std::cout << "====================================\n";

    std::cout << "Lexical Errors  : " << lexical_errors << "\n";
    std::cout << "Syntax Errors   : " << syntax_errors << "\n";
    std::cout << "Semantic Errors : " << semantic_errors << "\n";

    std::cout << "------------------------------------\n";
    std::cout << "Total Errors    : " << total_errors << "\n";

    if (total_errors == 0) {
        std::cout << "\nProgram is valid!\n";
    } else {
        std::cout << "\nProgram contains errors.\n";
    }

    std::cout << "====================================\n";

    return 0;
}
