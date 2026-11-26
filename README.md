# Compiler Error Detector and Handler

A beginner-friendly mini compiler for a Compiler Construction course.

It reads a small C-like language and reports **lexical**, **syntax**, and **semantic** errors. After a syntax error it **recovers** and keeps checking the rest of the file.

Built with **C++**, **Flex** (lexer), and **Bison** (parser).

---

## Folder structure

```text
Suntax-Error-Detector/
├── src/
│   ├── main.cpp              Driver program
│   ├── error.h / error.cpp   Central error reporter
│   ├── text.l                Flex lexer
│   ├── parser.y              Bison grammar + symbol table
│   ├── input.txt             Valid sample program
│   └── invalid_input.txt     Invalid sample program
├── tests/                    Required test cases
├── build/                    Generated lexer, parser, compiler.exe
├── output/
│   └── output.txt            Last analysis report
├── Makefile                  Git Bash / MSYS make
├── build.bat                 Windows CMD build
└── README.md
```

---

## Mini language

| Feature | Example |
|---|---|
| Types | `int`, `float` |
| Declaration | `int age;` `float salary;` |
| Assignment | `age = 20;` |
| Arithmetic | `+ - * /` and parentheses |
| Print | `print(age);` `print(10 + 20);` |
| Comments | `// this is a comment` |

Declarations and assignments are separate (no `int age = 20;`).

---

## How to build and run

Tools used in this project (MinGW / MSYS):

- `g++` 8.1
- `flex` 2.5.35
- `bison` 2.4.2
- `make` 3.81

### Git Bash / MSYS

```bash
make
build/compiler.exe src/input.txt
```

Useful targets:

```bash
make            # build compiler.exe
make run        # analyze src/input.txt
make clean      # delete generated files
```

The report is printed on the screen **and** saved to `output/output.txt`.

### Windows CMD

```bat
build.bat
build\compiler.exe src\input.txt
```

Manual CMD commands (same as `build.bat`):

```bat
if not exist build mkdir build
if not exist output mkdir output
bison -d -o build\parser.cpp src\parser.y
flex -o build\lexer.cpp src\text.l
g++ -std=c++17 -Wall -Wextra -Wno-register -Wno-unused-function -Ibuild -Isrc src\main.cpp src\error.cpp build\parser.cpp build\lexer.cpp -o build\compiler.exe
build\compiler.exe src\input.txt
```

If Bison creates `build\parser.h` instead of `build\parser.hpp`, copy it:

```bat
copy /Y build\parser.h build\parser.hpp
```

---

## How Flex and Bison work together

```text
source file
    |
    v
 Flex (text.l)  ---- tokens ---->  Bison (parser.y)
    |                                  |
    | keywords, ids, numbers,          | grammar rules
    | operators, invalid chars         | symbol table
    |                                  | semantic checks
    v                                  v
 lexical errors                   syntax + semantic errors
                                          |
                                          v
                                   error.cpp report
```

1. **Flex** reads characters and groups them into tokens (`INT`, `IDENTIFIER`, `+`, `;`, ...).
2. **Bison** reads that token stream and checks whether it matches the grammar.
3. When a name is declared or used, Bison looks it up in the **symbol table**.
4. Every error goes through `report_error()` so the messages look the same.

`main.cpp` opens the input file, sets `yyin`, calls `yyparse()`, then prints the summary.

---

## Error types (simple definitions)

**Lexical error** — a character or word that is not allowed in the language.

- `@` is not an operator
- `12.5.6` is not a valid number

**Syntax error** — tokens are valid, but the **order** is wrong.

- missing `;`
- missing `)`
- `age = 10 + ;` (missing operand)

**Semantic error** — the shape of the statement is legal, but the **meaning** is wrong.

- variable used before declaration
- variable declared twice
- `int` variable assigned a `float` value
- mixing `int` and `float` in one arithmetic expression
- division by literal `0`

---

## Symbol table

A small array of records:

```text
index | name    | type
------|---------|------
0     | age     | int
1     | salary  | float
```

- **Declare:** if the name is already in the table → duplicate declaration. Otherwise append it.
- **Use:** if the name is not in the table → undeclared variable. Otherwise use its type for type checking.

---

## Error recovery

Bison does not always stop at the first syntax error.

The grammar includes:

```text
statement : error ';'   { yyerrok; }
```

Meaning:

1. `error` is a special token that means “a syntax error already happened”.
2. The parser **discards tokens** until it finds a semicolon (end of a statement).
3. `yyerrok;` tells Bison the error is handled, so the **next** statements are checked normally.

That is why this file reports one syntax error and still accepts the later statements:

```c
int age;
age = 10 + ;
int marks;
marks = 90;
print(marks);
```

To avoid getting stuck, recovery always consumes the semicolon (it does not loop on the same token). Duplicate identical messages on the same line are filtered in `error.cpp`.

---

## Project flowchart

```text
                    START
                      |
                      v
              Open source file
                      |
                      v
           Flex scans next token
                      |
          +-----------+-----------+
          |                       |
     invalid char /           valid token
     invalid number                 |
          |                         v
          v                  Bison matches grammar
     LEXICAL ERROR                  |
          |              +----------+-----------+
          |              |                      |
          |         syntax mismatch        rule matches
          |              |                      |
          |              v                      v
          |      SYNTAX ERROR          semantic checks
          |      recover at ';'         (symbol table)
          |              |                      |
          |              |           undeclared / duplicate /
          |              |           type mismatch / div by 0
          |              |                      |
          |              |                      v
          |              |              SEMANTIC ERROR (continue)
          |              |                      |
          +--------------+----------------------+
                      |
                      v
              More tokens left?
                 /        \
               yes         no
                |           |
                v           v
           next token   print summary
                            |
                            v
                           END
```

---

## Tests actually run

| Test | Input | Result |
|---|---|---|
| 1 Valid program | `tests/test1_valid.txt` | 0 errors |
| 2 Duplicate declaration | `int age;` twice | 1 semantic |
| 3 Undeclared variable | `marks = 90;` | 1 semantic |
| 4 Missing semicolon | `int age` | 1 syntax |
| 5 Type mismatch | `age = 5.5;` with `int age` | 1 semantic |
| 6 Invalid character | `age = 20 @ 5;` | 1 lexical |
| 7 Invalid expression | `age = 10 + ;` | 1 syntax |
| 8 Error recovery | bad `+ ;` then valid statements | 1 syntax, later lines accepted |

Run them:

```bash
build/compiler.exe tests/test1_valid.txt
build/compiler.exe tests/test2_duplicate.txt
build/compiler.exe tests/test3_undeclared.txt
build/compiler.exe tests/test4_missing_semicolon.txt
build/compiler.exe tests/test5_type_mismatch.txt
build/compiler.exe tests/test6_invalid_character.txt
build/compiler.exe tests/test7_invalid_expression.txt
build/compiler.exe tests/test8_recovery.txt
```

---

## Expected output (valid program)

```text
========================================
       COMPILER ERROR DETECTOR
========================================

LEXICAL ERRORS   : 0
SYNTAX ERRORS    : 0
SEMANTIC ERRORS  : 0
----------------------------------------
TOTAL ERRORS     : 0
========================================

Program is valid. No errors found!
```

If any error exists, the last line is:

```text
Program analysis completed with errors.
```

---

## Viva questions and short answers

**1. What is the difference between a lexer and a parser?**  
The lexer turns characters into tokens. The parser checks whether those tokens form a legal program.

**2. Why do we use Flex?**  
Flex generates a fast scanner from regular expressions in `text.l`.

**3. Why do we use Bison?**  
Bison generates a parser from grammar rules in `parser.y`.

**4. What is `yylex()`?**  
The function Flex generates. Bison calls it whenever it needs the next token.

**5. What is `yyparse()`?**  
The function Bison generates. It runs the syntax analysis.

**6. What is `yylineno`?**  
The current line number, maintained by Flex (`%option yylineno`).

**7. What is a token?**  
A classified piece of input: keyword, identifier, number, operator, or punctuation.

**8. What is a grammar?**  
Rules that describe legal sequences of tokens, for example `declaration : INT IDENTIFIER ';'`.

**9. What is a syntax error?**  
Input that does not match any grammar rule.

**10. What is a semantic error?**  
Grammatically legal input with a wrong meaning (undeclared name, type clash).

**11. What is a symbol table?**  
A list of declared names and their types.

**12. How do you detect a duplicate declaration?**  
Look up the name before inserting it. If it is already present, report an error.

**13. How do you detect an undeclared variable?**  
Look up the name on use. If it is missing, report an error.

**14. How do you detect a type mismatch?**  
Compare the variable’s stored type with the type of the expression.

**15. What is operator precedence?**  
`*` and `/` bind tighter than `+` and `-`. In Bison this is written with `%left`.

**16. What does `%left '+' '-'` mean?**  
Those operators are left-associative: `1-2-3` means `(1-2)-3`.

**17. What is error recovery?**  
Continuing analysis after an error so later mistakes can still be found.

**18. What does the `error` token mean in Bison?**  
It marks the place where a syntax error occurred so you can skip to a safe point.

**19. Why recover at a semicolon?**  
A semicolon ends a statement, which is a natural place to start checking again.

**20. What does `yyerrok` do?**  
It tells Bison the error was handled, so the next real error will be reported.

**21. Why not stop at the first error?**  
A compiler should help the programmer by listing as many independent problems as it can.

**22. How are comments ignored?**  
The Flex rule `"//".*` matches them and returns no token.

**23. What does `%option noyywrap` do?**  
It tells Flex there is only one input file, so it does not call `yywrap()`.

**24. Why is the lexer file named `text.l`?**  
That is the Flex source file in this project. Flex still generates `lexer.cpp`.

**25. How is division by zero detected?**  
If the right-hand expression is known to be the constant `0` or `0.0` at compile time.

---

## Limitations (honest)

- No `if`, `while`, functions, or arrays.
- No `int age = 10;` in one statement (declare, then assign).
- Division by zero is detected only when the divisor is a compile-time zero.
- Recovery is mainly semicolon-based. A missing semicolon at end of file is reported at EOF.
- Mixed `int` and `float` arithmetic is treated as a semantic error (strict checking).

These limits keep the grammar small enough to explain in a viva.
