%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "error.h"

int yylex(void);
void yyerror(const char *message);

extern "C" int lexer_line(void);
extern "C" int lexer_prev_line(void);
extern "C" const char *lexer_token_text(void);

#define MAX_SYMBOLS 200
#define MAX_NAME    64

typedef struct {
    char name[MAX_NAME];
    int type;
    int depth;
} Symbol;

static Symbol symbol_table[MAX_SYMBOLS];
static int symbol_count = 0;
static int scope_depth = 0;
static int current_fn_type = -1;
static int suppress_line = -1;
static char msgbuf[320];

static void parser_recovered(void) {
    suppress_line = -1;
}

static void enter_scope(void) {
    scope_depth++;
}

static void leave_scope(void) {
    while (symbol_count > 0 && symbol_table[symbol_count - 1].depth == scope_depth) {
        symbol_count--;
    }
    if (scope_depth > 0) scope_depth--;
}

static int lookup_symbol(const char *name) {
    int i;
    for (i = symbol_count - 1; i >= 0; i--) {
        if (strcmp(symbol_table[i].name, name) == 0) return i;
    }
    return -1;
}

static int declared_here(const char *name) {
    int i;
    for (i = symbol_count - 1; i >= 0; i--) {
        if (symbol_table[i].depth != scope_depth) break;
        if (strcmp(symbol_table[i].name, name) == 0) return i;
    }
    return -1;
}

static const char *type_name(int type) {
    if (type == TYPE_INT) return "int";
    if (type == TYPE_FLOAT) return "float";
    if (type == TYPE_STRING) return "string";
    return "unknown";
}

static int declare_variable(const char *name, int type, int line) {
    int existing = declared_here(name);
    if (existing >= 0) {
        report_error(ERR_SEMANTIC, line, "Duplicate variable declaration", name);
        return symbol_table[existing].type;
    }
    if (symbol_count >= MAX_SYMBOLS) {
        report_error(ERR_SEMANTIC, line, "Symbol table is full", name);
        return TYPE_ERROR;
    }
    snprintf(symbol_table[symbol_count].name, MAX_NAME, "%s", name);
    symbol_table[symbol_count].type = type;
    symbol_table[symbol_count].depth = scope_depth;
    symbol_count++;
    return type;
}

static int get_variable_type(const char *name, int line) {
    int index = lookup_symbol(name);
    if (index < 0) {
        report_error(ERR_SEMANTIC, line, "Use of undeclared variable", name);
        return TYPE_ERROR;
    }
    return symbol_table[index].type;
}

static void check_assignment(int var_type, int expr_type, int line, const char *name) {
    if (var_type == TYPE_ERROR || expr_type == TYPE_ERROR) return;
    if (var_type == expr_type) return;
    snprintf(msgbuf, sizeof(msgbuf),
             "Type mismatch in assignment: cannot assign %s to %s",
             type_name(expr_type), type_name(var_type));
    report_error(ERR_SEMANTIC, line, msgbuf, name);
}

static void check_return(int expr_type, int line) {
    if (current_fn_type < 0) {
        report_error(ERR_SEMANTIC, line, "Return statement used outside a function", "return");
        return;
    }
    if (current_fn_type == TYPE_ERROR || expr_type == TYPE_ERROR) return;
    if (current_fn_type == expr_type) return;
    snprintf(msgbuf, sizeof(msgbuf),
             "Type mismatch in return: cannot return %s from %s function",
             type_name(expr_type), type_name(current_fn_type));
    report_error(ERR_SEMANTIC, line, msgbuf, "return");
}

static int combine_arith_type(int left_type, int right_type, const char *op, int line) {
    if (left_type == TYPE_ERROR || right_type == TYPE_ERROR) return TYPE_ERROR;
    if (left_type == TYPE_STRING || right_type == TYPE_STRING || left_type != right_type) {
        snprintf(msgbuf, sizeof(msgbuf),
                 "Type mismatch: operator %s cannot be applied to %s and %s",
                 op, type_name(left_type), type_name(right_type));
        report_error(ERR_SEMANTIC, line, msgbuf, op);
        return TYPE_ERROR;
    }
    return left_type;
}

static int relation_type(int left_type, int right_type, const char *op, int line) {
    int combined = combine_arith_type(left_type, right_type, op, line);
    if (combined == TYPE_ERROR) return TYPE_ERROR;
    return TYPE_INT;
}
%}

%error-verbose
%locations

%union {
    char *text;
    int type;
    struct {
        int type;
        int is_zero;
    } expr;
}

%token INT FLOAT PRINT IF ELSE WHILE RETURN
%token <text> IDENTIFIER
%token <expr> INTEGER_LITERAL FLOAT_LITERAL STRING_LITERAL
%token EQ NE LE GE
%token INVALID

%type <type> data_type
%type <expr> expression

%nonassoc IFX
%nonassoc ELSE
%left EQ NE LE GE '<' '>'
%left '+' '-'
%left '*' '/'
%left INVALID
%right UMINUS

%destructor { free($$); } IDENTIFIER

%%

program:
    top_list
    ;

top_list:
    top_list top_item
    | /* empty source is valid */
    ;

top_item:
    statement
    | function_definition
    ;

function_definition:
    data_type IDENTIFIER '(' ')'
    {
        current_fn_type = $1;
    }
    block
    {
        current_fn_type = -1;
        free($2);
    }
    ;

block:
    '{'
    {
        enter_scope();
    }
    statements
    '}'
    {
        leave_scope();
    }
    ;

statements:
    statements statement
    | /* empty block is valid */
    ;

statement:
    declaration
    | assignment
    | print_statement
    | return_statement
    | if_statement
    | while_statement
    | block
    | ';'
    | INVALID
    | error ';'
    {
        yyerrok;
        parser_recovered();
    }
    ;

declaration:
    data_type IDENTIFIER ';'
    {
        declare_variable($2, $1, @2.first_line);
        free($2);
    }
    | data_type IDENTIFIER '=' expression ';'
    {
        int stored = declare_variable($2, $1, @2.first_line);
        check_assignment(stored, $4.type, @2.first_line, $2);
        free($2);
    }
    | data_type IDENTIFIER '=' expression error
    {
        int stored = declare_variable($2, $1, @2.first_line);
        check_assignment(stored, $4.type, @2.first_line, $2);
        free($2);
        yyerrok;
        parser_recovered();
    }
    | data_type IDENTIFIER error
    {
        declare_variable($2, $1, @2.first_line);
        free($2);
        yyerrok;
        parser_recovered();
    }
    ;

data_type:
    INT   { $$ = TYPE_INT; }
    | FLOAT { $$ = TYPE_FLOAT; }
    ;

assignment:
    IDENTIFIER '=' expression ';'
    {
        int variable_type = get_variable_type($1, @1.first_line);
        check_assignment(variable_type, $3.type, @1.first_line, $1);
        free($1);
    }
    | IDENTIFIER '=' expression error
    {
        int variable_type = get_variable_type($1, @1.first_line);
        check_assignment(variable_type, $3.type, @1.first_line, $1);
        free($1);
        yyerrok;
        parser_recovered();
    }
    | IDENTIFIER expression ';'
    {
        report_error(ERR_SYNTAX, @1.first_line, "Missing assignment operator", $1);
        free($1);
    }
    ;

print_statement:
    PRINT '(' expression ')' ';'
    | PRINT '(' expression ')' error
    {
        yyerrok;
        parser_recovered();
    }
    | PRINT '(' expression error ';'
    {
        yyerrok;
        parser_recovered();
    }
    | PRINT error ';'
    {
        yyerrok;
        parser_recovered();
    }
    ;

return_statement:
    RETURN expression ';'
    {
        check_return($2.type, @1.first_line);
    }
    | RETURN expression error
    {
        check_return($2.type, @1.first_line);
        yyerrok;
        parser_recovered();
    }
    | RETURN ';'
    {
        if (current_fn_type < 0) {
            report_error(ERR_SEMANTIC, @1.first_line,
                         "Return statement used outside a function", "return");
        } else {
            report_error(ERR_SEMANTIC, @1.first_line,
                         "Type mismatch in return: a value is required", "return");
        }
    }
    ;

if_statement:
    IF '(' expression ')' statement %prec IFX
    | IF '(' expression ')' statement ELSE statement
    ;

while_statement:
    WHILE '(' expression ')' statement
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
    | STRING_LITERAL
    {
        $$ = $1;
        $$.type = TYPE_STRING;
        $$.is_zero = 0;
    }
    | IDENTIFIER
    {
        $$.type = get_variable_type($1, @1.first_line);
        $$.is_zero = 0;
        free($1);
    }
    | expression '+' expression
    {
        $$.type = combine_arith_type($1.type, $3.type, "+", @2.first_line);
        $$.is_zero = ($1.is_zero && $3.is_zero) ? 1 : 0;
    }
    | expression '-' expression
    {
        $$.type = combine_arith_type($1.type, $3.type, "-", @2.first_line);
        $$.is_zero = 0;
    }
    | expression '*' expression
    {
        $$.type = combine_arith_type($1.type, $3.type, "*", @2.first_line);
        $$.is_zero = ($1.is_zero || $3.is_zero) ? 1 : 0;
    }
    | expression '/' expression
    {
        $$.type = combine_arith_type($1.type, $3.type, "/", @2.first_line);
        $$.is_zero = 0;
        if ($3.is_zero && $$.type != TYPE_ERROR) {
            report_error(ERR_SEMANTIC, @2.first_line, "Division by zero", "/");
            $$.type = TYPE_ERROR;
        }
    }
    | expression EQ expression
    {
        $$.type = relation_type($1.type, $3.type, "==", @2.first_line);
        $$.is_zero = 0;
    }
    | expression NE expression
    {
        $$.type = relation_type($1.type, $3.type, "!=", @2.first_line);
        $$.is_zero = 0;
    }
    | expression '<' expression
    {
        $$.type = relation_type($1.type, $3.type, "<", @2.first_line);
        $$.is_zero = 0;
    }
    | expression '>' expression
    {
        $$.type = relation_type($1.type, $3.type, ">", @2.first_line);
        $$.is_zero = 0;
    }
    | expression LE expression
    {
        $$.type = relation_type($1.type, $3.type, "<=", @2.first_line);
        $$.is_zero = 0;
    }
    | expression GE expression
    {
        $$.type = relation_type($1.type, $3.type, ">=", @2.first_line);
        $$.is_zero = 0;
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

static int message_has(const char *message, const char *needle) {
    return message != NULL && strstr(message, needle) != NULL;
}

static int is_eof_message(const char *message) {
    return message_has(message, "unexpected $end")
        || message_has(message, "end of file")
        || message_has(message, "unexpected end");
}

static int syntax_line(const char *message) {
    int line = lexer_line();
    int prev = lexer_prev_line();
    const char *token = lexer_token_text();

    if (message_has(message, "unexpected") &&
        prev > 0 && line > prev &&
        (message_has(message, "IDENTIFIER") ||
         message_has(message, "INT") ||
         message_has(message, "FLOAT") ||
         message_has(message, "PRINT") ||
         message_has(message, "IF") ||
         message_has(message, "WHILE") ||
         message_has(message, "RETURN") ||
         strcmp(token, "}") == 0)) {
        return prev;
    }
    if (!is_eof_message(message) &&
        message_has(message, "expecting ';'") &&
        !message_has(message, "unexpected ';'") &&
        prev > 0 && line > prev) {
        return prev;
    }
    if (line < 1) return 1;
    return line;
}

static const char *friendly_syntax(const char *message) {
    static char descbuf[512];
    const char *raw = message ? message : "invalid statement";
    int eof = is_eof_message(message);

    if (eof && message_has(message, "expecting ')'")) return "Missing closing parenthesis.";
    if (eof && message_has(message, "expecting '('")) return "Missing opening parenthesis.";
    if (eof && message_has(message, "expecting '}'")) return "Missing closing brace.";
    if (eof && message_has(message, "expecting '{'")) return "Missing opening brace.";
    if (eof && message_has(message, "expecting ';'")) return "Missing semicolon.";
    if (eof) return "Unexpected end of file. A semicolon, parenthesis, or brace may be missing.";

    if (message_has(message, "unexpected ';'") &&
        message_has(message, "expecting IDENTIFIER") &&
        !message_has(message, "INTEGER") &&
        !message_has(message, "FLOAT") &&
        !message_has(message, "STRING")) {
        return "Invalid variable declaration. Expected an identifier.";
    }
    if (message_has(message, "unexpected ';'")) return "Missing operand or invalid expression.";
    if (message_has(message, "expecting ')'")) return "Missing closing parenthesis.";
    if (message_has(message, "expecting '('")) return "Missing opening parenthesis.";
    if (message_has(message, "expecting '}'")) return "Missing closing brace.";
    if (message_has(message, "expecting '{'")) return "Missing opening brace.";
    if (message_has(message, "expecting ';'")) return "Missing semicolon.";
    if (message_has(message, "unexpected ELSE")) return "Else without a matching if.";
    if ((message_has(message, "unexpected IDENTIFIER") ||
         message_has(message, "unexpected INT") ||
         message_has(message, "unexpected FLOAT") ||
         message_has(message, "unexpected PRINT") ||
         message_has(message, "unexpected IF") ||
         message_has(message, "unexpected WHILE") ||
         message_has(message, "unexpected RETURN")) &&
        !message_has(message, "unexpected ';'")) {
        return "Missing semicolon.";
    }

    if (strncmp(raw, "syntax error, ", 14) == 0) raw += 14;
    else if (strncmp(raw, "parse error, ", 13) == 0) raw += 13;
    snprintf(descbuf, sizeof(descbuf), "Invalid statement: %s.", raw);
    return descbuf;
}

void yyerror(const char *message) {
    int line = syntax_line(message);
    const char *token;

    if (line == suppress_line) return;
    suppress_line = line;

    if (is_eof_message(message)) token = "end of file";
    else token = lexer_token_text();

    report_error(ERR_SYNTAX, line, friendly_syntax(message), token);
}
