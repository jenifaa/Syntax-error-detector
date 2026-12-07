# GNU Make 3.81 compatible. Do not use grouped targets (&:) or Bison 3-only flags.
CXX    = g++
FLEX   = flex
BISON  = bison

# -Wno-register: old Flex 2.5 emits `register`, which C++17 rejects as a warning.
CXXFLAGS = -std=c++17 -Wall -Wextra -Wno-register -Wno-unused-function -Ibuild -Isrc

SRC    = src
BUILD  = build
OUTPUT = output

TARGET = $(BUILD)/compiler.exe

.PHONY: all run test clean dirs

all: $(TARGET)

dirs:
	@if [ ! -d $(BUILD) ]; then mkdir $(BUILD); fi
	@if [ ! -d $(OUTPUT) ]; then mkdir $(OUTPUT); fi

$(BUILD)/parser.cpp: $(SRC)/parser.y
	-$(MAKE) dirs
	$(BISON) -d -o $(BUILD)/parser.cpp $(SRC)/parser.y
	@if [ -f $(BUILD)/parser.h ]; then cp $(BUILD)/parser.h $(BUILD)/parser.hpp; fi

$(BUILD)/lexer.cpp: $(SRC)/text.l $(BUILD)/parser.cpp
	$(FLEX) -o $(BUILD)/lexer.cpp $(SRC)/text.l

$(TARGET): $(SRC)/main.cpp $(SRC)/error.cpp $(BUILD)/parser.cpp $(BUILD)/lexer.cpp
	-$(MAKE) dirs
	$(CXX) $(CXXFLAGS) $(SRC)/main.cpp $(SRC)/error.cpp $(BUILD)/parser.cpp $(BUILD)/lexer.cpp -o $(TARGET)

run: $(TARGET)
	$(TARGET) $(SRC)/input.txt

test: $(TARGET)
	-$(TARGET) tests/test1_valid.txt
	-$(TARGET) tests/test2_duplicate.txt
	-$(TARGET) tests/test3_undeclared.txt
	-$(TARGET) tests/test4_missing_semicolon.txt
	-$(TARGET) tests/test5_type_mismatch.txt
	-$(TARGET) tests/test6_invalid_character.txt
	-$(TARGET) tests/test7_invalid_expression.txt
	-$(TARGET) tests/test8_recovery.txt
	-$(TARGET) tests/case1_valid_main.txt
	-$(TARGET) tests/case2_lexical.txt
	-$(TARGET) tests/case3_missing_semi.txt
	-$(TARGET) tests/case4_undeclared.txt
	-$(TARGET) tests/case5_multiple.txt

clean:
	-rm -f $(BUILD)/parser.cpp $(BUILD)/parser.hpp $(BUILD)/parser.h
	-rm -f $(BUILD)/parser.output $(BUILD)/lexer.cpp $(TARGET)
	-rm -f $(OUTPUT)/output.txt
