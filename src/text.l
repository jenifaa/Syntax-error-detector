
%option noyywrap
%option yylineno

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "parser.hpp"

int lexical_errors = 0;
%}

%%

"int"       { return INT; }
"float"     { return FLOAT; }
"print"     { return PRINT; }

[0-9]+"."[0-9]+ {
    return FLOAT_LITERAL;
}

[0-9]+ {
    return INTEGER_LITERAL;
}

[a-zA-Z_][a-zA-Z0-9_]* {
    yylval.text = (char *)malloc(yyleng + 1);

    if (!yylval.text) {
        fprintf(stderr, "Memory allocation failed.\n");
        exit(1);
    }

    strcpy(yylval.text, yytext);
    return IDENTIFIER;
}

"//".* {
    /* Ignore single-line comments */
}

[ \t\r]+ {
    /* Ignore spaces and tabs */
}

\n {
    /* Line numbers handled by Flex */
}

"+"     { return '+'; }
"-"     { return '-'; }
"*"     { return '*'; }
"/"     { return '/'; }
"="     { return '='; }
";"     { return ';'; }
"("     { return '('; }
")"     { return ')'; }

. {
    printf("Lexical Error [Line %d]: Invalid character '%s'\n",
           yylineno, yytext);

    lexical_errors++;
    return INVALID;
}

%%
