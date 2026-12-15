# Old.Chat para iOS antigo (4.2.1 - 10.x) - PROTOTIPO / IDEIA PARA O FUTURO.
#
# Por enquanto nao ha compilacao nem publicacao para iPhone: este Makefile
# fica guardado como estudo de como o bundle era montado (clang + SDK antigo
# do iPhone OS, alvo armv7 e armv6 opcional para o iPhone 3G, deployment
# target 4.2.1, sem depender da GUI do Xcode). Nenhum passo aqui chama
# codesign/productbuild/xcodebuild de archive.
#
# Uso:
#   make app            -> so o bundle build/OldChat.app
#   make ARMV6=1 app    -> fat armv6+armv7 (exige SDK iOS 6.1/Xcode 4.6.3)
#   make clean
#   SDK_DIR=/caminho/do/sdk make app   (override manual do SDK)

SHELL := /bin/sh
APP_NAME   := OldChat
BUNDLE_ID  := chat.oldchat.ios
MIN_OS     := 4.2.1
BUILD_DIR  := build
OBJ_DIR    := $(BUILD_DIR)/obj
APP_DIR    := $(BUILD_DIR)/$(APP_NAME).app

# --- deteccao do SDK do iPhone OS -------------------------------------------
ifndef SDK_DIR
SDK_DIR := $(shell xcrun --sdk iphoneos --show-sdk-path 2>/dev/null)
endif
ifeq ($(SDK_DIR),)
# fallback: procura um Xcode instalado (normal ou packs antigos do Xcodes.app)
SDK_DIR := $(firstword $(wildcard \
	/Applications/Xcode*.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS*.sdk \
	$(HOME)/Downloads/Xcode*.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS*.sdk))
endif
ifeq ($(SDK_DIR),)
$(error SDK do iPhone OS nao encontrado. Instale o Xcode 5.1.1 (recomendado) ou defina SDK_DIR=...)
endif

CC      := xcrun clang
SRC     := $(wildcard src/*.m)
FRAMEWORKS := -framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore

# fat armv6+armv7 somente quando pedido (iPhone 3G/4.2.1); armv7 e o padrao
ifeq ($(ARMV6),1)
ARCHS := armv6 armv7
else
ARCHS := armv7
endif

CFLAGS_COMMON := -isysroot $(SDK_DIR) -miphoneos-version-min=$(MIN_OS) -O2 -Wall -Wextra \
	-Wno-unused-parameter -fno-objc-arc -I src

.PHONY: all app clean check-sdk
all: app

check-sdk:
	@echo "SDK:     $(SDK_DIR)"
	@echo "Alvos:   $(ARCHS)  (minimo iOS $(MIN_OS))"
	@file $(SDK_DIR)/usr/lib/libobjc.A.tbd 2>/dev/null || true

# --- objetos por arquitetura --------------------------------------------------
$(OBJ_DIR)/%.armv7.o: src/%.m
	@mkdir -p $(OBJ_DIR)
	$(CC) $(CFLAGS_COMMON) -arch armv7 -c $< -o $@

$(OBJ_DIR)/%.armv6.o: src/%.m
	@mkdir -p $(OBJ_DIR)
	$(CC) $(CFLAGS_COMMON) -arch armv6 -c $< -o $@

OBJS_armv7 := $(patsubst src/%.m,$(OBJ_DIR)/%.armv7.o,$(SRC))
OBJS_armv6 := $(patsubst src/%.m,$(OBJ_DIR)/%.armv6.o,$(SRC))

$(BUILD_DIR)/$(APP_NAME).armv7: $(OBJS_armv7)
	@mkdir -p $(BUILD_DIR)
	$(CC) -isysroot $(SDK_DIR) -arch armv7 -miphoneos-version-min=$(MIN_OS) \
		$(OBJS_armv7) -o $@ $(FRAMEWORKS)

$(BUILD_DIR)/$(APP_NAME).armv6: $(OBJS_armv6)
	@mkdir -p $(BUILD_DIR)
	$(CC) -isysroot $(SDK_DIR) -arch armv6 -miphoneos-version-min=$(MIN_OS) \
		$(OBJS_armv6) -o $@ $(FRAMEWORKS)

ifeq ($(ARMV6),1)
$(BUILD_DIR)/$(APP_NAME): $(BUILD_DIR)/$(APP_NAME).armv6 $(BUILD_DIR)/$(APP_NAME).armv7
	lipo -create $(BUILD_DIR)/$(APP_NAME).armv6 $(BUILD_DIR)/$(APP_NAME).armv7 -output $@
else
$(BUILD_DIR)/$(APP_NAME): $(BUILD_DIR)/$(APP_NAME).armv7
	cp $< $@
endif

# --- bundle -------------------------------------------------------------------
app: $(APP_DIR)

$(APP_DIR): $(BUILD_DIR)/$(APP_NAME) Info.plist $(wildcard Resources/*.png)
	@mkdir -p $(APP_DIR)
	cp $(BUILD_DIR)/$(APP_NAME) $(APP_DIR)/$(APP_NAME)
	cp Info.plist $(APP_DIR)/Info.plist
	-cp Resources/*.png $(APP_DIR)/
	printf 'APPL????' > $(APP_DIR)/PkgInfo
	@echo "Bundle pronto: $(APP_DIR) ($(ARCHS))"
	@file $(APP_DIR)/$(APP_NAME)

clean:
	rm -rf $(BUILD_DIR)
