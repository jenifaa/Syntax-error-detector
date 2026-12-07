%option noyywrap
%option yylineno
%option never-interactive
%x COMMENT

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "error.h"
#include "parser.hpp"

static int yycolumn = 1;
static int real_line = 1;
static int prev_line = 1;
static char token_text[128];
static char prev_text[128];

static void mark_real_token(void) {
    prev_line = real_line;
    real_line = yylineno;
    snprintf(prev_text, sizeof(prev_text), "%s", token_text);
    snprintf(token_text, sizeof(token_text), "%s", yytext);
    yylloc.first_line = yylineno;
    yylloc.last_line = yylineno;
    yylloc.first_column = yycolumn;
    yylloc.last_column = yycolumn + (int)yyleng - 1;
    if (yylloc.last_column < yylloc.first_column) yylloc.last_column = yylloc.first_column;
    yycolumn += (int)yyleng;
}

#define TOK(token) do { mark_real_token(); return (token); } while (0)

extern "C" int lexer_line(void) { return real_line < 1 ? 1 : real_line; }
extern "C" int lexer_prev_line(void) { return prev_line < 1 ? 1 : prev_line; }
extern "C" const char *lexer_token_text(void) { return token_text; }
%}

DIGIT    [0-9]
LETTER   [a-zA-Z_]

%%

"int"       { TOK(INT); }
"float"     { TOK(FLOAT); }
"print"     { TOK(PRINT); }
"if"        { TOK(IF); }
"else"      { TOK(ELSE); }
"while"     { TOK(WHILE); }
"return"    { TOK(RETURN); }

"//".*      { yycolumn += (int)yyleng; }
"/*"        { BEGIN(COMMENT); yycolumn += (int)yyleng; }

<COMMENT>"*/" { BEGIN(INITIAL); yycolumn += (int)yyleng; }
<COMMENT>\n   { yycolumn = 1; }
<COMMENT>.    { yycolumn += (int)yyleng; }
<COMMENT><<EOF>> {
    report_error(ERR_LEXICAL, yylineno, "Unterminated block comment", "/*");
    return 0;
}

[ \t\r]+    { yycolumn += (int)yyleng; }

\n          { yycolumn = 1; }

\"([^\"\\\n]|\\.)*\" {
    yylval.expr.type = TYPE_STRING;
    yylval.expr.is_zero = 0;
    TOK(STRING_LITERAL);
}

\"([^\"\\\n]|\\.)* {
    report_error(ERR_LEXICAL, yylineno, "Unterminated string", yytext);
    TOK(INVALID);
}

{DIGIT}+"."{DIGIT}+("."{DIGIT}+)+ {
    report_error(ERR_LEXICAL, yylineno, "Invalid numeric literal", yytext);
    TOK(INVALID);
}

{DIGIT}+"."{DIGIT}*{LETTER}({LETTER}|{DIGIT})* {
    report_error(ERR_LEXICAL, yylineno, "Invalid numeric literal", yytext);
    TOK(INVALID);
}

{DIGIT}+{LETTER}({LETTER}|{DIGIT})* {
    report_error(ERR_LEXICAL, yylineno, "Invalid identifier", yytext);
    TOK(INVALID);
}

{DIGIT}+"." {
    report_error(ERR_LEXICAL, yylineno, "Invalid numeric literal", yytext);
    TOK(INVALID);
}

{DIGIT}+"."{DIGIT}+ {
    yylval.expr.type = TYPE_FLOAT;
    yylval.expr.is_zero = (atof(yytext) == 0.0) ? 1 : 0;
    TOK(FLOAT_LITERAL);
}

{DIGIT}+ {
    yylval.expr.type = TYPE_INT;
    yylval.expr.is_zero = (atoi(yytext) == 0) ? 1 : 0;
    TOK(INTEGER_LITERAL);
}

{LETTER}({LETTER}|{DIGIT})* {
    yylval.text = (char *)malloc((size_t)yyleng + 1);
    if (!yylval.text) {
        fprintf(stderr, "Memory allocation failed.\n");
        exit(1);
    }
    memcpy(yylval.text, yytext, (size_t)yyleng + 1);
    TOK(IDENTIFIER);
}

"=="    { TOK(EQ); }
"!="    { TOK(NE); }
"<="    { TOK(LE); }
">="    { TOK(GE); }
"+"     { TOK('+'); }
"-"     { TOK('-'); }
"*"     { TOK('*'); }
"/"     { TOK('/'); }
"="     { TOK('='); }
"<"     { TOK('<'); }
">"     { TOK('>'); }
";"     { TOK(';'); }
"("     { TOK('('); }
")"     { TOK(')'); }
"{"     { TOK('{'); }
"}"     { TOK('}'); }

. {
    report_error(ERR_LEXICAL, yylineno, "Invalid character", yytext);
    TOK(INVALID);
}

%%
