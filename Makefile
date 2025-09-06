PROJECT=s21_matrix_oop
TARGET=$(PROJECT).a

CC = clang++
FLAGS = -Wall -Wextra -Werror -std=c++17

OBJDIR = obj/

SOURCES = $(wildcard functions/*.cpp functions/lin_al/*.cpp functions/operations/*.cpp)
OBJECTS = $(patsubst %.cpp, $(OBJDIR)%.o, $(SOURCES))
TEST = s21_test

DATE = $(shell date -R)
P = -pedantic
DB = -g -O0

OS := $(shell uname)
UBUNTU := $(shell hostnamectl | grep -o 'Ubuntu')
MAC_X86 := $(shell uname -a | grep -o _X86_64)
MAC_M1 := $(shell uname -a | grep -o _ARM64)

ifeq ($(OS), Linux)
	TEST_LIBS = -lgtest -lgtest_main -lpthread -lrt -lm -lsubunit
	MATH = -lm
	OPEN = xdg-open
else ifeq ($(UBUNTU), Ubuntu)
	TEST_FLAGS = -lgtest -lgtest_main -lpthread -lrt -lm -lsubunit
	OPEN = open
endif

ifeq ($(MAC_M1), _ARM64)
	TEST_LIBS := $(shell pkg-config --libs --cflags gtest)
	OPEN = open
endif

ifeq ($(MAC_X86), _X86_64)
	TEST_LIBS = $(shell pkg-config --libs --cflags gtest) -lm
	OPEN = open
endif

all: clean $(TARGET)

build: all

repo:
	mkdir -p $(OBJDIR)functions/lin_al $(OBJDIR)functions/operations

$(OBJDIR)%.o: %.cpp | repo
	$(CC) $(FLAGS) -c $< -o $@

$(TARGET): repo $(OBJECTS)
	ar rcs $(TARGET) $(OBJDIR)functions/*.o $(OBJDIR)functions/lin_al/*.o $(OBJDIR)functions/operations/*.o
	ranlib $(TARGET)

test: reset $(TARGET)
	mkdir -p logs
	$(CC) $(FLAGS) tests/*.cpp $(OBJECTS) $(TEST_LIBS) -o $(TEST)
	./$(TEST)

brew:
	curl -fsSL https://rawgit.com/kube/42homebrew/master/install.sh | zsh
	reset
	brew install lcov
	brew install check
	sleep 1
	reset
gcov_flag:
	$(eval FLAGS += -fprofile-arcs -ftest-coverage --coverage)
gcov_report: clean gcov_flag test
	mkdir -p report
	lcov --capture --directory . --output-file coverage.info
	genhtml coverage.info --output-directory report
	rm -rf *.gcno *.gcda *.gcov *.info obj/functions/*.gcno
	$(OPEN) report/functions/index.html

gcov_report_true: clean gcov_flag test
	mkdir -p report
	gcovr -r . --html --html-details  -o ./report/report.html
	rm -rf *.gcno *.gcda *.gcov *.info obj/functions/*.gcno
	$(OPEN) report/report.html

fix:
	cp ../materials/linters/.clang-format ../src/.clang-format
	cp ../materials/linters/.clang-format ../src/functions/.clang-format
	cp ../materials/linters/.clang-format ../src/functions/lin_al/.clang-format
	cp ../materials/linters/.clang-format ../src/functions/operations/.clang-format
	cp ../materials/linters/.clang-format ../src/tests/.clang-format
	
	clang-format -n *.h functions/*.cpp functions/lin_al/*.cpp functions/operations/*.cpp tests/*.cpp tests/*.cpp
	clang-format -i *.h functions/*.cpp functions/lin_al/*.cpp functions/operations/*.cpp tests/*.cpp tests/*.cpp
	sleep 1
	reset
	clang-format -n functions/*.cpp functions/lin_al/*.cpp functions/operations/*.cpp tests/*.cpp

add_db_flag:
	$(eval FLAGS += $(DB))
mem: clean add_db_flag test
ifeq ($(OS),Linux)
	valgrind -s --trace-children=yes --track-fds=yes --track-origins=yes --leak-check=full --show-leak-kinds=all --show-reachable=yes ./$(TEST)
else
	leaks --atExit -- ./$(TEST)
endif

cpp: reset
	cppcheck --enable=all --suppress=missingIncludeSystem ./*.cpp *.h ./tests/*.cpp ./functions/*/*.cpp 

rebuild: clean build
	
clean:
	rm -rf $(TEST) *.o *.a *.gcno *.gcda *.gcov *.info report a.out *.dSYM obj .clang-format */.clang-format */*/.clang-format logs
	reset

reset:
	reset | bash