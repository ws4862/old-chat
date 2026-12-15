# Old.Chat para iOS antigo (4.2.1 - 10.x) - build sem Xcode GUI e SEM assinatura.
#
# Compila com clang do Xcode usando o SDK do iPhone OS, alvo armv7 (e armv6
# opcional para o iPhone 3G), deployment target 4.2.1. O .ipa gerado e
# UNSIGNED (so o Payload/OldChat.app zipado): nao precisa de conta paga,
# certificado nem provisioning profile. Instala em aparelho com jailbreak
# (ver README.md). Nenhum passo aqui chama codesign/productbuild/xcodebuild
# de archive, entao funciona igual no Xcode 5.1.1 (recomendado) e em versoes
# mais novas que ainda tenham as bibliotecas armv7 no SDK (ate o Xcode 9.4.1).
#
# Uso:
#   make ipa            -> OldChat.ipa (armv7, iOS 4.2.1-10)
#   make ipa ARMV6=1    -> fat armv6+armv7 (inclui iPhone 3G; exige SDK iOS 6.1/Xcode 4.6.3)
#   make app            -> so o bundle build/OldChat.app
#   make clean
#   SDK_DIR=/caminho/do/sdk make ipa   (override manual do SDK)

SHELL := /bin/sh
APP_NAME   := OldChat
BUNDLE_ID  := chat.oldchat.ios
MIN_OS     := 4.2.1
BUILD_DIR  := build
OBJ_DIR    := $(BUILD_DIR)/obj
APP_DIR    := $(BUILD_DIR)/$(APP_NAME).app
IPA_FILE   := OldChat.ipa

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

.PHONY: all ipa app clean check-sdk
all: ipa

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

# --- IPA unsigned (sem assinatura, sem provisioning) --------------------------
ipa: $(IPA_FILE)

$(IPA_FILE): $(APP_DIR)
	rm -rf $(BUILD_DIR)/Payload $(IPA_FILE)
	mkdir -p $(BUILD_DIR)/Payload
	cp -R $(APP_DIR) $(BUILD_DIR)/Payload/$(APP_NAME).app
	cd $(BUILD_DIR) && zip -qry ../$(IPA_FILE) Payload
	@echo "IPA UNSIGNED gerado: $(IPA_FILE) (instale em aparelho com jailbreak - ver README.md)"
	@ls -lh $(IPA_FILE)

clean:
	rm -rf $(BUILD_DIR) $(IPA_FILE)
