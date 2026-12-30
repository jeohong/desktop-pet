// 펫 창을 모든 데스크탑과 전체화면 앱 위에 보이게 하고, Dock 아이콘을 숨긴다.
// Godot에는 이 설정이 없어서 AppKit을 직접 호출한다.
#import <Cocoa/Cocoa.h>
#include "gdextension_interface.h"

static BOOL isEditor = NO;
static NSTimer *timer = nil;

static void applyOverlay(void) {
	if (isEditor) {
		return;   // 편집기 창은 건드리지 않는다
	}
	if (NSApp.activationPolicy != NSApplicationActivationPolicyAccessory) {
		[NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
	}
	NSWindowCollectionBehavior behavior =
			NSWindowCollectionBehaviorCanJoinAllSpaces |
			NSWindowCollectionBehaviorFullScreenAuxiliary;
	if (@available(macOS 13.0, *)) {
		behavior |= NSWindowCollectionBehaviorCanJoinAllApplications;
	}
	// 털뭉치, 휴지통처럼 나중에 생기는 창도 있어서 매번 확인한다
	for (NSWindow *window in NSApp.windows) {
		if (window.level >= NSFloatingWindowLevel && window.collectionBehavior != behavior) {
			window.collectionBehavior = behavior;
		}
	}
}

static void initialize(void *userdata, GDExtensionInitializationLevel level) {
	if (level == GDEXTENSION_INITIALIZATION_EDITOR) {
		isEditor = YES;   // 이 단계는 편집기에서만 호출된다
	}
	if (level == GDEXTENSION_INITIALIZATION_SCENE) {
		timer = [NSTimer timerWithTimeInterval:0.25 repeats:YES block:^(NSTimer *t) {
			applyOverlay();
		}];
		[NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
	}
}

static void deinitialize(void *userdata, GDExtensionInitializationLevel level) {
	if (level == GDEXTENSION_INITIALIZATION_SCENE) {
		[timer invalidate];
		timer = nil;
	}
}

__attribute__((visibility("default")))
GDExtensionBool macos_overlay_init(GDExtensionInterfaceGetProcAddress get_proc_address,
		GDExtensionClassLibraryPtr library, GDExtensionInitialization *init) {
	init->initialize = initialize;
	init->deinitialize = deinitialize;
	init->userdata = NULL;
	init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	return 1;
}
