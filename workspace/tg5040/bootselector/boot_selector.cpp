#include <SDL2/SDL.h>

#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <unistd.h>
#include <vector>

namespace {

struct Glyph {
	char character;
	unsigned char rows[7];
};

const Glyph glyphs[] = {
	{'A', {14, 17, 17, 31, 17, 17, 17}}, {'B', {30, 17, 17, 30, 17, 17, 30}},
	{'C', {14, 17, 16, 16, 16, 17, 14}}, {'D', {30, 17, 17, 17, 17, 17, 30}},
	{'E', {31, 16, 16, 30, 16, 16, 31}}, {'F', {31, 16, 16, 30, 16, 16, 16}},
	{'G', {14, 17, 16, 23, 17, 17, 15}}, {'H', {17, 17, 17, 31, 17, 17, 17}},
	{'I', {14, 4, 4, 4, 4, 4, 14}}, {'J', {7, 2, 2, 2, 18, 18, 12}},
	{'K', {17, 18, 20, 24, 20, 18, 17}}, {'L', {16, 16, 16, 16, 16, 16, 31}},
	{'M', {17, 27, 21, 21, 17, 17, 17}}, {'N', {17, 25, 21, 19, 17, 17, 17}},
	{'O', {14, 17, 17, 17, 17, 17, 14}}, {'P', {30, 17, 17, 30, 16, 16, 16}},
	{'Q', {14, 17, 17, 17, 21, 18, 13}}, {'R', {30, 17, 17, 30, 20, 18, 17}},
	{'S', {15, 16, 16, 14, 1, 1, 30}}, {'T', {31, 4, 4, 4, 4, 4, 4}},
	{'U', {17, 17, 17, 17, 17, 17, 14}}, {'V', {17, 17, 17, 17, 17, 10, 4}},
	{'W', {17, 17, 17, 21, 21, 21, 10}}, {'X', {17, 17, 10, 4, 10, 17, 17}},
	{'Y', {17, 17, 10, 4, 4, 4, 4}}, {'Z', {31, 1, 2, 4, 8, 16, 31}},
	{'0', {14, 17, 19, 21, 25, 17, 14}}, {'1', {4, 12, 4, 4, 4, 4, 14}},
	{'2', {14, 17, 1, 2, 4, 8, 31}}, {'3', {30, 1, 1, 14, 1, 1, 30}},
	{'4', {2, 6, 10, 18, 31, 2, 2}}, {'5', {31, 16, 16, 30, 1, 1, 30}},
	{'6', {14, 16, 16, 30, 17, 17, 14}}, {'7', {31, 1, 2, 4, 8, 8, 8}},
	{'8', {14, 17, 17, 14, 17, 17, 14}}, {'9', {14, 17, 17, 15, 1, 1, 14}},
	{':', {0, 4, 4, 0, 4, 4, 0}}, {'-', {0, 0, 0, 31, 0, 0, 0}},
	{'.', {0, 0, 0, 0, 0, 12, 12}}
};

const Glyph* findGlyph(char character) {
	for (unsigned int i = 0; i < sizeof(glyphs) / sizeof(glyphs[0]); ++i) {
		if (glyphs[i].character == character) return &glyphs[i];
	}
	return NULL;
}

void fill(SDL_Surface* surface, int x, int y, int width, int height, Uint32 color) {
	SDL_Rect rectangle = {x, y, width, height};
	SDL_FillRect(surface, &rectangle, color);
}

void drawText(SDL_Surface* surface, const char* text, int x, int y, int scale, Uint32 color, bool centered) {
	const int characterWidth = 6 * scale;
	const int textWidth = static_cast<int>(std::strlen(text)) * characterWidth - scale;
	if (centered) x -= textWidth / 2;

	for (const char* cursor = text; *cursor; ++cursor, x += characterWidth) {
		char character = *cursor;
		if (character >= 'a' && character <= 'z') character -= 'a' - 'A';
		const Glyph* glyph = findGlyph(character);
		if (!glyph) continue;

		for (int row = 0; row < 7; ++row) {
			for (int column = 0; column < 5; ++column) {
				if (glyph->rows[row] & (1 << (4 - column))) {
					fill(surface, x + column * scale, y + row * scale, scale, scale, color);
				}
			}
		}
	}
}

bool render(SDL_Window* window, int selected, bool nextuiAvailable, unsigned int secondsLeft) {
	SDL_Surface* surface = SDL_GetWindowSurface(window);
	if (!surface) return false;

	const int width = surface->w;
	const int height = surface->h;
	const int scale = (width / 320 < height / 240 ? width / 320 : height / 240) > 0
		? (width / 320 < height / 240 ? width / 320 : height / 240)
		: 1;
	const Uint32 background = SDL_MapRGB(surface->format, 16, 20, 29);
	const Uint32 muted = SDL_MapRGB(surface->format, 132, 145, 164);
	const Uint32 text = SDL_MapRGB(surface->format, 242, 245, 249);
	const Uint32 selectedColor = SDL_MapRGB(surface->format, 43, 107, 151);
	const Uint32 stockColor = selected == 0 ? SDL_MapRGB(surface->format, 48, 113, 82) : SDL_MapRGB(surface->format, 35, 44, 58);
	const Uint32 nextuiColor = !nextuiAvailable ? SDL_MapRGB(surface->format, 30, 34, 41)
		: (selected == 1 ? selectedColor : SDL_MapRGB(surface->format, 35, 44, 58));

	SDL_FillRect(surface, NULL, background);
	drawText(surface, "SELECT STARTUP", width / 2, height / 5, scale * 2, text, true);
	drawText(surface, "CHOOSE STOCK OR NEXTUI", width / 2, height / 5 + 24 * scale, scale, muted, true);

	const int cardWidth = width * 36 / 100;
	const int cardHeight = height * 27 / 100;
	const int cardY = height * 38 / 100;
	const int leftX = width * 10 / 100;
	const int rightX = width * 54 / 100;

	fill(surface, leftX, cardY, cardWidth, cardHeight, stockColor);
	fill(surface, rightX, cardY, cardWidth, cardHeight, nextuiColor);
	drawText(surface, "STOCK", leftX + cardWidth / 2, cardY + cardHeight / 3, scale * 2, text, true);
	drawText(surface, "FIRMWARE UI", leftX + cardWidth / 2, cardY + cardHeight * 2 / 3, scale, muted, true);
	drawText(surface, "NEXTUI", rightX + cardWidth / 2, cardY + cardHeight / 3, scale * 2,
		nextuiAvailable ? text : muted, true);
	drawText(surface, nextuiAvailable ? "NEXTUI INTERFACE" : "NOT INSTALLED",
		rightX + cardWidth / 2, cardY + cardHeight * 2 / 3, scale, muted, true);

	char countdown[32];
	std::snprintf(countdown, sizeof(countdown), "AUTO STOCK IN %u", secondsLeft);
	drawText(surface, "LEFT RIGHT CHANGE   A SELECT   B STOCK", width / 2, height * 79 / 100, scale, muted, true);
	drawText(surface, countdown, width / 2, height * 88 / 100, scale, text, true);
	return SDL_UpdateWindowSurface(window) == 0;
}

int parseTimeout(int argc, char** argv, bool* nextuiAvailable) {
	int timeoutMs = 5000;
	for (int i = 1; i < argc; ++i) {
		if (std::strcmp(argv[i], "--nextui-available") == 0) {
			*nextuiAvailable = true;
		} else if (std::strcmp(argv[i], "--nextui-unavailable") == 0) {
			*nextuiAvailable = false;
		} else if (std::strcmp(argv[i], "--timeout-ms") == 0 && i + 1 < argc) {
			char* end = NULL;
			errno = 0;
			long value = std::strtol(argv[++i], &end, 10);
			if (errno || !end || *end || value < 1 || value > 60000) return -1;
			timeoutMs = static_cast<int>(value);
		} else {
			return -1;
		}
	}
	return timeoutMs;
}

} // namespace

int main(int argc, char** argv) {
	bool nextuiAvailable = false;
	const int timeoutMs = parseTimeout(argc, argv, &nextuiAvailable);
	if (timeoutMs < 0) return 1;

	alarm(10);
	if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_JOYSTICK) < 0) {
		SDL_Quit();
		return 1;
	}
	SDL_JoystickEventState(SDL_ENABLE);
	std::vector<SDL_Joystick*> joysticks;
	for (int i = 0; i < SDL_NumJoysticks(); ++i) {
		SDL_Joystick* joystick = SDL_JoystickOpen(i);
		if (joystick) joysticks.push_back(joystick);
	}

	SDL_Window* window = SDL_CreateWindow("Startup selector", SDL_WINDOWPOS_UNDEFINED,
		SDL_WINDOWPOS_UNDEFINED, 0, 0, SDL_WINDOW_SHOWN);
	if (!window || !SDL_GetWindowSurface(window)) {
		if (window) SDL_DestroyWindow(window);
		for (std::vector<SDL_Joystick*>::iterator it = joysticks.begin(); it != joysticks.end(); ++it) {
			SDL_JoystickClose(*it);
		}
		SDL_Quit();
		return 1;
	}
	SDL_ShowCursor(SDL_DISABLE);

	int selected = 0;
	const Uint32 start = SDL_GetTicks();
	bool chosen = false;
	bool failed = false;
	while (!chosen && !failed) {
		const Uint32 elapsed = SDL_GetTicks() - start;
		if (elapsed >= static_cast<Uint32>(timeoutMs)) break;
		const unsigned int left = (timeoutMs - elapsed + 999) / 1000;
		if (!render(window, selected, nextuiAvailable, left)) {
			failed = true;
			break;
		}

		SDL_Event event;
		while (SDL_PollEvent(&event)) {
			if (event.type == SDL_QUIT) {
				chosen = true;
				selected = 0;
			} else if (event.type == SDL_KEYDOWN && !event.key.repeat) {
				switch (event.key.keysym.sym) {
					case SDLK_LEFT:
					case SDLK_UP:
						if (nextuiAvailable) selected = 0;
						break;
					case SDLK_RIGHT:
					case SDLK_DOWN:
						if (nextuiAvailable) selected = 1;
						break;
					case SDLK_RETURN:
					case SDLK_SPACE:
						chosen = true;
						break;
					case SDLK_ESCAPE:
						chosen = true;
						selected = 0;
						break;
					default:
						break;
				}
			} else if (event.type == SDL_JOYBUTTONDOWN) {
				if (event.jbutton.button == 0) {
					chosen = true;
					selected = 0;
				} else if (event.jbutton.button == 1) {
					chosen = true;
				}
			} else if (event.type == SDL_JOYHATMOTION) {
				if ((event.jhat.value & SDL_HAT_LEFT) || (event.jhat.value & SDL_HAT_UP)) {
					if (nextuiAvailable) selected = 0;
				} else if ((event.jhat.value & SDL_HAT_RIGHT) || (event.jhat.value & SDL_HAT_DOWN)) {
					if (nextuiAvailable) selected = 1;
				}
			} else if (event.type == SDL_JOYAXISMOTION && (event.jaxis.axis == 0 || event.jaxis.axis == 1)) {
				if (event.jaxis.value < -16000 && nextuiAvailable) selected = 0;
				else if (event.jaxis.value > 16000 && nextuiAvailable) selected = 1;
			}
		}

		SDL_Delay(16);
	}

	SDL_DestroyWindow(window);
	for (std::vector<SDL_Joystick*>::iterator it = joysticks.begin(); it != joysticks.end(); ++it) {
		SDL_JoystickClose(*it);
	}
	SDL_Quit();
	alarm(0);
	if (failed) return 1;
	return selected == 1 && nextuiAvailable ? 10 : 0;
}
