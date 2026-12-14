PLATFORM = tg5040

include ../../$(PLATFORM)/platform/makefile.env

CXX = $(CROSS_COMPILE)g++
TARGET = build/boot-selector
SOURCE = boot_selector.cpp

CXXFLAGS += $(CFLAGS) -O2 -Wall -Wextra -std=c++11
SDL_LIBS = $(shell pkg-config --libs-only-L sdl2) -lSDL2

.PHONY: all clean

all: $(TARGET)

$(TARGET): $(SOURCE) Makefile
	mkdir -p build
	$(CXX) $(CXXFLAGS) $(SOURCE) -o $@ $(SDL_LIBS)

clean:
	rm -f $(TARGET)
