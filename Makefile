
%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int yylex(void);
void yyerror(const char *message);

extern int yylineno;
extern int lexical_errors;

#define TYPE_ERROR 0
#define TYPE_INT   1
#define TYPE_FLOAT 2

int syntax_errors = 0;
int semantic_errors = 0;

typedef struct {
    char name[100];
    int type;
} Symbol;

Symbol symbol_table[100];
int symbol_count = 0;

/* Search for a variable */
int lookup(char *name) {
    for (int i = 0; i < symbol_count; i++) {
        if (strcmp(symbol_table[i].name, name) == 0) {
            return i;
        }
    }
    return -1;
}

/* Declare a variable */
void declare_variable(char *name, int type) {

    if (lookup(name) != -1) {
        printf("Semantic Error [Line %d]: "
               "Variable '%s' is already declared.\n",
               yylineno, name);

        semantic_errors++;
        return;
    }

    if (symbol_count >= 100) {
        printf("Semantic Error: Symbol table is full.\n");
        semantic_errors++;
        return;
    }

    strcpy(symbol_table[symbol_count].name, name);
    symbol_table[symbol_count].type = type;
    symbol_count++;
}

/* Check whether a variable exists */
int get_variable_type(char *name) {

    int index = lookup(name);

    if (index == -1) {
        printf("Semantic Error [Line %d]: "
               "Variable '%s' is not declared.\n",
               yylineno, name);

        semantic_errors++;
        return TYPE_ERROR;
    }

    return symbol_table[index].type;
}
%}

%define parse.error detailed

%union {
    char *text;
    int type;
}

%token INT FLOAT PRINT
%token <text> IDENTIFIER
%token INTEGER_LITERAL FLOAT_LITERAL
%token INVALID

%type <type> data_type expression

%left '+' '-'
%left '*' '/'
%right UMINUS

%%

program:
    statements
    ;

statements:
    statements statement
    |
    ;

statement:

    declaration

    | assignment

    | print_statement

    | error ';'
      {
          printf("Error Handler: Recovered at line %d. "
                 "Skipping invalid statement.\n", yylineno);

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
            $3 != TYPE_ERROR &&
            variable_type != $3) {

            printf("Semantic Error [Line %d]: "
                   "Type mismatch for variable '%s'.\n",
                   yylineno, $1);

            semantic_errors++;
        }

        free($1);
    }
    ;

print_statement:
    PRINT '(' expression ')' ';'
    ;

expression:

    INTEGER_LITERAL
    {
        $$ = TYPE_INT;
    }

    | FLOAT_LITERAL
    {
        $$ = TYPE_FLOAT;
    }

    | IDENTIFIER
    {
        $$ = get_variable_type($1);
        free($1);
    }

    | expression '+' expression
    {
        if ($1 == TYPE_ERROR || $3 == TYPE_ERROR)
            $$ = TYPE_ERROR;
        else
            $$ = ($1 == TYPE_FLOAT || $3 == TYPE_FLOAT)
                 ? TYPE_FLOAT : TYPE_INT;
    }

    | expression '-' expression
    {
        if ($1 == TYPE_ERROR || $3 == TYPE_ERROR)
            $$ = TYPE_ERROR;
        else
            $$ = ($1 == TYPE_FLOAT || $3 == TYPE_FLOAT)
                 ? TYPE_FLOAT : TYPE_INT;
    }

    | expression '*' expression
    {
        if ($1 == TYPE_ERROR || $3 == TYPE_ERROR)
            $$ = TYPE_ERROR;
        else
            $$ = ($1 == TYPE_FLOAT || $3 == TYPE_FLOAT)
                 ? TYPE_FLOAT : TYPE_INT;
    }

    | expression '/' expression
    {
        if ($1 == TYPE_ERROR || $3 == TYPE_ERROR)
            $$ = TYPE_ERROR;
        else
            $$ = ($1 == TYPE_FLOAT || $3 == TYPE_FLOAT)
                 ? TYPE_FLOAT : TYPE_INT;
    }

    | '(' expression ')'
    {
        $$ = $2;
    }

    | '-' expression %prec UMINUS
    {
        $$ = $2;
    }
    ;

%%

void yyerror(const char *message) {

    printf("Syntax Error [Line %d]: %s\n",
           yylineno, message);

    syntax_errors++;
}
