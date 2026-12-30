# CrossPet Minis — Theos tweak (iOS desk pet that follows Minis' active model)
TARGET := iphone:clang:16.5:15.0
ARCHS = arm64
THEOS_PACKAGE_SCHEME = rootless

PACKAGE_VERSION = 1.27.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = CrossPetMinis
CrossPetMinis_FILES = $(sort $(wildcard Sources/*.m))
CrossPetMinis_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-variable -Wno-unused-function -Wno-nullability-completeness
CrossPetMinis_FRAMEWORKS = UIKit Foundation CoreMotion Security QuartzCore CoreGraphics
CrossPetMinis_LIBRARIES = sqlite3
CrossPetMinis_LDFLAGS = -sectcreate __DATA __cpassets $(THEOS_PROJECT_DIR)/build/assets.bin

include $(THEOS_MAKE_PATH)/tweak.mk
