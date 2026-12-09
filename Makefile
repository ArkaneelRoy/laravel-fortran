# Laravel Fortran - zero-dependency HTTP framework build.
#
# Compiles src/lf_core.c + all framework Fortran modules into the
# self-contained static archive build/liblaravelfortran.a, then links both
# binaries (build/laravel-fortran, build/artisan) against it. Scaffolded
# controllers in app/controllers/*.f90 are picked up automatically.
#
# Default toolchain targets LLVM flang-new + clang (e.g. Termux/Android).
# Override for GNU: make FC=gfortran CC=gcc
#
# NOTE: GNU make predefines FC (f77), CC (cc), FFLAGS and CFLAGS as built-in
# defaults, so "?=" would never fire. We detect that case via $(origin ...)
# and fall back: flang-new -> gfortran, clang -> gcc.

ifneq (,$(filter undefined default,$(origin FC)))
FC := $(shell command -v flang-new >/dev/null 2>&1 && echo flang-new || \
              { command -v gfortran >/dev/null 2>&1 && echo gfortran; } || \
              echo flang-new)
endif
ifneq (,$(filter undefined default,$(origin CC)))
CC := $(shell command -v clang >/dev/null 2>&1 && echo clang || \
             { command -v gcc >/dev/null 2>&1 && echo gcc; } || \
             echo clang)
endif
ifneq (,$(filter undefined default,$(origin FFLAGS)))
FFLAGS := -O2
endif
ifneq (,$(filter undefined default,$(origin CFLAGS)))
CFLAGS := -O2
endif

BUILD := build
LIB := $(BUILD)/liblaravelfortran.a

C_OBJS := $(BUILD)/lf_core.o
F_OBJS := $(BUILD)/c_sockets.o $(BUILD)/http_types.o $(BUILD)/http_parser.o \
          $(BUILD)/middleware.o $(BUILD)/router.o $(BUILD)/response.o \
          $(BUILD)/eloquent.o $(BUILD)/laravel_fortran.o
FRAMEWORK := $(C_OBJS) $(F_OBJS)

# Controllers scaffolded by ./artisan make:controller compile automatically.
CONTROLLER_SRCS := $(wildcard app/controllers/*.f90)
CONTROLLER_OBJS := $(patsubst app/controllers/%.f90,$(BUILD)/controllers/%.o, \
                    $(CONTROLLER_SRCS))

SERVER_OBJS := $(BUILD)/routes.o $(CONTROLLER_OBJS) $(BUILD)/main.o
ARTISAN_OBJS := $(BUILD)/routes.o $(CONTROLLER_OBJS) $(BUILD)/artisan.o

# gfortran uses -J, flang-new understands both; -J is accepted by both.
MODFLAG := -J $(BUILD)

.PHONY: all clean run

all: $(BUILD)/laravel-fortran $(BUILD)/artisan

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/%.o: src/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD)/%.o: src/%.f90 | $(BUILD)
	$(FC) $(FFLAGS) $(MODFLAG) -c $< -o $@

$(BUILD)/%.o: app/%.f90 | $(BUILD)
	$(FC) $(FFLAGS) $(MODFLAG) -c $< -o $@

$(BUILD)/controllers/%.o: app/controllers/%.f90 | $(BUILD)
	@mkdir -p $(dir $@)
	$(FC) $(FFLAGS) $(MODFLAG) -c $< -o $@

$(LIB): $(FRAMEWORK)
	ar rcs $@ $^

$(BUILD)/laravel-fortran: $(SERVER_OBJS) $(LIB)
	$(FC) $(FFLAGS) -o $@ $(SERVER_OBJS) $(LIB)

$(BUILD)/artisan: $(ARTISAN_OBJS) $(LIB)
	$(FC) $(FFLAGS) -o $@ $(ARTISAN_OBJS) $(LIB)

# Explicit .mod dependency order:
# lf_core.o -> c_sockets.o -> http_types.o -> http_parser.o -> middleware.o
# -> router.o -> response.o -> eloquent.o -> laravel_fortran.o
# -> routes.o -> main.o / artisan.o / controllers/*.o
$(BUILD)/http_parser.o: $(BUILD)/http_types.o
$(BUILD)/middleware.o: $(BUILD)/http_types.o
$(BUILD)/router.o: $(BUILD)/http_types.o $(BUILD)/middleware.o
$(BUILD)/response.o: $(BUILD)/http_types.o
$(BUILD)/eloquent.o: $(BUILD)/c_sockets.o
$(BUILD)/laravel_fortran.o: $(BUILD)/c_sockets.o $(BUILD)/http_types.o \
                           $(BUILD)/http_parser.o $(BUILD)/middleware.o \
                           $(BUILD)/router.o $(BUILD)/response.o
$(BUILD)/routes.o: $(BUILD)/laravel_fortran.o $(BUILD)/eloquent.o
$(BUILD)/main.o: $(BUILD)/routes.o
$(BUILD)/artisan.o: $(BUILD)/routes.o
$(CONTROLLER_OBJS): $(BUILD)/laravel_fortran.o $(BUILD)/eloquent.o

run: $(BUILD)/artisan
	./$(BUILD)/artisan serve 8080

clean:
	rm -rf $(BUILD)
