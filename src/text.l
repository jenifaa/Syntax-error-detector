%option noyywrap
%option yylineno
%option never-interactive

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "error.h"
#include "parser.hpp"

/* Flex 2.5.x may still declare these; silence unused-function warnings. */
#ifdef YY_NO_UNPUT
#endif
%}

DIGIT    [0-9]
LETTER   [a-zA-Z_]

%%

"int"       { return INT; }
"float"     { return FLOAT; }
"print"     { return PRINT; }

"//".*      { /* Ignore the rest of a single-line comment. */ }

[ \t\r]+    { /* Ignore spaces, tabs, and Windows CR characters. */ }

\n          { /* Flex updates yylineno automatically. */ }

{DIGIT}+"."{DIGIT}+("."{DIGIT}+)+ {
    /* Example: 12.5.6  -> more than one decimal point */
    report_error(ERR_LEXICAL, yylineno, "Invalid numeric literal", yytext);
    return INVALID;
}

{DIGIT}+"."{DIGIT}*{LETTER}({LETTER}|{DIGIT})* {
    report_error(ERR_LEXICAL, yylineno, "Invalid numeric literal", yytext);
    return INVALID;
}

{DIGIT}+{LETTER}({LETTER}|{DIGIT})* {
    /* Example: 9abc  -> digits glued to letters */
    report_error(ERR_LEXICAL, yylineno, "Invalid identifier", yytext);
    return INVALID;
}

{DIGIT}+"."{DIGIT}+ {
    yylval.expr.type = TYPE_FLOAT;
    yylval.expr.is_zero = (atof(yytext) == 0.0) ? 1 : 0;
    return FLOAT_LITERAL;
}

{DIGIT}+ {
    yylval.expr.type = TYPE_INT;
    yylval.expr.is_zero = (atoi(yytext) == 0) ? 1 : 0;
    return INTEGER_LITERAL;
}

{LETTER}({LETTER}|{DIGIT})* {
    yylval.text = (char *)malloc(yyleng + 1);
    if (!yylval.text) {
        fprintf(stderr, "Memory allocation failed.\n");
        exit(1);
    }
    strcpy(yylval.text, yytext);
    return IDENTIFIER;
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
    /*
     * Return INVALID so the parser can accept it inside an expression
     * (for example: age = 20 @ 5;) without adding a second syntax error.
     */
    report_error(ERR_LEXICAL, yylineno, "Invalid character", yytext);
    return INVALID;
}

%%
