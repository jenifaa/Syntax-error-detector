%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "error.h"

int yylex(void);
void yyerror(const char *message);

extern int yylineno;

#define MAX_SYMBOLS 100
#define MAX_NAME    64

typedef struct {
    char name[MAX_NAME];
    int type;
} Symbol;

static Symbol symbol_table[MAX_SYMBOLS];
static int symbol_count = 0;

static int lookup_symbol(const char *name) {
    int i;
    for (i = 0; i < symbol_count; i++) {
        if (strcmp(symbol_table[i].name, name) == 0) {
            return i;
        }
    }
    return -1;
}

static void declare_variable(const char *name, int type) {
    if (lookup_symbol(name) != -1) {
        report_error(ERR_SEMANTIC, yylineno,
                     "Duplicate variable declaration", name);
        return;
    }

    if (symbol_count >= MAX_SYMBOLS) {
        report_error(ERR_SEMANTIC, yylineno,
                     "Symbol table is full", name);
        return;
    }

    strncpy(symbol_table[symbol_count].name, name, MAX_NAME - 1);
    symbol_table[symbol_count].name[MAX_NAME - 1] = '\0';
    symbol_table[symbol_count].type = type;
    symbol_count++;
}

static int get_variable_type(const char *name) {
    int index = lookup_symbol(name);
    if (index == -1) {
        report_error(ERR_SEMANTIC, yylineno,
                     "Use of undeclared variable", name);
        return TYPE_ERROR;
    }
    return symbol_table[index].type;
}

static int combine_arith_type(int left_type, int right_type, const char *op) {
    if (left_type == TYPE_ERROR || right_type == TYPE_ERROR) {
        return TYPE_ERROR;
    }

    if (left_type != right_type) {
        report_error(ERR_SEMANTIC, yylineno,
                     "Invalid operation on incompatible types", op);
        return TYPE_ERROR;
    }

    return left_type;
}
%}

%error-verbose

%union {
    char *text;
    int type;
    struct {
        int type;
        int is_zero;
    } expr;
}

%token INT FLOAT PRINT
%token <text> IDENTIFIER
%token <expr> INTEGER_LITERAL FLOAT_LITERAL
%token INVALID

%type <type> data_type
%type <expr> expression

%left '+' '-'
%left '*' '/'
%left INVALID
%right UMINUS

%destructor { free($$); } IDENTIFIER

%%

program:
    statements
    ;

statements:
    statements statement
    | /* empty program is allowed */
    ;

statement:
    declaration
    | assignment
    | print_statement
    /*
     * Error recovery at statement boundaries.
     * The special token `error` tells Bison: "a syntax error happened here".
     * Then we wait for a semicolon, skip the rest of the broken statement,
     * call yyerrok so later statements can be checked, and continue.
     * This avoids stopping after the first syntax error.
     */
    | error ';'
      {
          yyerrok;
      }
    ;

declaration:
    data_type IDENTIFIER ';'
    {
        declare_variable($2, $1);
        free($2);
    }
    ;

data_type:
    INT
    {
        $$ = TYPE_INT;
    }
    | FLOAT
    {
        $$ = TYPE_FLOAT;
    }
    ;

assignment:
    IDENTIFIER '=' expression ';'
    {
        int variable_type = get_variable_type($1);

        if (variable_type != TYPE_ERROR &&
            $3.type != TYPE_ERROR &&
            variable_type != $3.type) {
            report_error(ERR_SEMANTIC, yylineno,
                         "Type mismatch in assignment", $1);
        }

        free($1);
    }
    | IDENTIFIER expression ';'
    {
        /* Example: age 10;  -> assignment operator is missing */
        report_error(ERR_SYNTAX, yylineno,
                     "Missing assignment operator", $1);
        free($1);
    }
    ;

print_statement:
    PRINT '(' expression ')' ';'
    | PRINT '(' expression error ';'
    {
        report_error(ERR_SYNTAX, yylineno,
                     "Missing closing parenthesis in print statement", "print");
        yyerrok;
    }
    | PRINT error ';'
    {
        report_error(ERR_SYNTAX, yylineno,
                     "Invalid print statement", "print");
        yyerrok;
    }
    ;

expression:
    INTEGER_LITERAL
    {
        $$ = $1;
        $$.type = TYPE_INT;
    }
    | FLOAT_LITERAL
    {
        $$ = $1;
        $$.type = TYPE_FLOAT;
    }
    | IDENTIFIER
    {
        $$.type = get_variable_type($1);
        $$.is_zero = 0;
        free($1);
    }
    | expression '+' expression
    {
        $$.type = combine_arith_type($1.type, $3.type, "+");
        $$.is_zero = ($1.is_zero && $3.is_zero) ? 1 : 0;
    }
    | expression '-' expression
    {
        $$.type = combine_arith_type($1.type, $3.type, "-");
        $$.is_zero = 0;
    }
    | expression '*' expression
    {
        $$.type = combine_arith_type($1.type, $3.type, "*");
        $$.is_zero = ($1.is_zero || $3.is_zero) ? 1 : 0;
    }
    | expression '/' expression
    {
        $$.type = combine_arith_type($1.type, $3.type, "/");
        $$.is_zero = 0;

        if ($3.is_zero) {
            report_error(ERR_SEMANTIC, yylineno,
                         "Division by zero", "/");
            $$.type = TYPE_ERROR;
        }
    }
    | '(' expression ')'
    {
        $$ = $2;
    }
    | '-' expression %prec UMINUS
    {
        $$ = $2;
    }
    | expression INVALID expression
    {
        /* Invalid character already reported by the lexer. */
        $$.type = TYPE_ERROR;
        $$.is_zero = 0;
    }
    | INVALID
    {
        $$.type = TYPE_ERROR;
        $$.is_zero = 0;
    }
    ;

%%

void yyerror(const char *message) {
    const char *description = "Unexpected token or invalid statement";

    if (message != NULL) {
        if (strstr(message, "unexpected $end") != NULL ||
            strstr(message, "end of file") != NULL) {
            description = "Unexpected end of file. A semicolon or parenthesis may be missing";
        } else if (strstr(message, "expecting ';'") != NULL) {
            description = "Missing semicolon or unexpected token before end of statement";
        } else if (strstr(message, "expecting ')'") != NULL) {
            description = "Missing closing parenthesis";
        } else if (strstr(message, "expecting '('") != NULL) {
            description = "Missing opening parenthesis";
        } else if (strstr(message, "expecting '='") != NULL) {
            description = "Missing assignment operator";
        } else if (strstr(message, "unexpected ';'") != NULL) {
            description = "Missing operand or invalid expression before semicolon";
        } else {
            description = message;
        }
    }

    report_error(ERR_SYNTAX, yylineno, description, NULL);
}
