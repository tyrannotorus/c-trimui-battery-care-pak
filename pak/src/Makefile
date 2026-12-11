# Battery Care pak — built inside a NextUI workspace.
# Cross-compiled in Docker; see the top-level Makefile.

ifeq (,$(CROSS_COMPILE))
$(error missing CROSS_COMPILE for this toolchain)
endif

PLATFORM ?= $(UNION_PLATFORM)
ifeq (,$(PLATFORM))
PLATFORM = tg5040
endif

# NextUI's own flags for the platform, as its tools use (h700 links GLESv2
# without the TrimUI SDK's libUMP, which H700 doesn't have).
include ../../$(PLATFORM)/platform/makefile.env

TARGET = batterycare
CC = $(CROSS_COMPILE)gcc

INCDIR  = -I. -I../../all/common/ -I../../$(PLATFORM)/platform/ -I../../$(PLATFORM)/libmsettings

SOURCE  = main.c settings.c settings_io.c \
          ui_fonts.c ui_utils.c \
          ../../all/common/utils.c \
          ../../all/common/api.c \
          ../../all/common/config.c \
          ../../all/common/scaler.c \
          ../../$(PLATFORM)/platform/platform.c

CFLAGS  += $(OPT) $(INCDIR) -DPLATFORM=\"$(PLATFORM)\" -std=gnu99
LDFLAGS += -L../../$(PLATFORM)/libmsettings -lmsettings

PRODUCT = ../bin/$(PLATFORM)/$(TARGET).elf

all:
	@mkdir -p ../bin/$(PLATFORM)
	$(CC) $(SOURCE) -o $(PRODUCT) $(CFLAGS) $(LDFLAGS)

clean:
	rm -f ../bin/$(PLATFORM)/$(TARGET).elf
