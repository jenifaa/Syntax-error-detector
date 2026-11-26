
CXX = g++
FLEX = flex
BISON = bison

CXXFLAGS = -std=c++17 -Wall -Wextra

SRC = src
BUILD = build
OUTPUT = output

TARGET = $(BUILD)/compiler.exe

all: $(TARGET)

$(BUILD):
	mkdir -p $(BUILD)

$(OUTPUT):
	mkdir -p $(OUTPUT)

$(BUILD)/parser.cpp $(BUILD)/parser.hpp &: $(SRC)/parser.y | $(BUILD)
	$(BISON) -d -o $(BUILD)/parser.cpp --defines=$(BUILD)/parser.hpp $(SRC)/parser.y

$(BUILD)/lexer.cpp: $(SRC)/text.l $(BUILD)/parser.hpp | $(BUILD)
	$(FLEX) -o $(BUILD)/lexer.cpp $(SRC)/text.l

$(TARGET): $(SRC)/main.cpp $(BUILD)/parser.cpp $(BUILD)/lexer.cpp | $(OUTPUT)
	$(CXX) $(CXXFLAGS) -I$(BUILD) $(SRC)/main.cpp $(BUILD)/parser.cpp $(BUILD)/lexer.cpp -o $(TARGET)

run: $(TARGET) | $(OUTPUT)
	./$(TARGET) $(SRC)/input.txt > $(OUTPUT)/output.txt
	cat $(OUTPUT)/output.txt

clean:
	rm -f $(BUILD)/parser.cpp $(BUILD)/parser.hpp
	rm -f $(BUILD)/lexer.cpp $(TARGET)
	rm -f $(OUTPUT)/output.txt

.PHONY: all run clean
