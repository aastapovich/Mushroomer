// Проверки не мешают играть: окно Godot рисует как обычно, но его не видно, и оно не забирает клавиатуру.
// Godot на Mac сам выталкивает себя вперёд, и настройками это не отключить. Подключает check.py, только к своим запускам.
#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>

static void swap(Class kind, SEL name, id block) {
	Method method = class_getInstanceMethod(kind, name);
	if (method) method_setImplementation(method, imp_implementationWithBlock(block));
}

static id awake;

__attribute__((constructor)) static void quiet(void) {
	// Невидимую программу Mac усыпляет — просим этого не делать
	awake = [NSProcessInfo.processInfo beginActivityWithOptions:NSActivityUserInitiatedAllowingIdleSystemSleep reason:@"check"];
	Class app = [NSApplication class], window = [NSWindow class], running = [NSRunningApplication class];
	Method policy = class_getInstanceMethod(app, @selector(setActivationPolicy:));
	BOOL (*set)(id, SEL, NSInteger) = (void *)method_getImplementation(policy);
	swap(app, @selector(setActivationPolicy:), ^BOOL(id me, NSInteger any) { return set(me, @selector(setActivationPolicy:), NSApplicationActivationPolicyProhibited); });
	swap(app, @selector(activateIgnoringOtherApps:), ^(id me, BOOL any) {});
	swap(app, NSSelectorFromString(@"activate"), ^(id me) {});
	swap(running, @selector(activateWithOptions:), ^BOOL(id me, NSUInteger any) { return NO; });
	void (^hide)(NSWindow *) = ^(NSWindow *me) {
		me.alphaValue = 0.0;
		me.ignoresMouseEvents = YES;
		[me orderBack:nil];
	};
	swap(window, @selector(makeKeyAndOrderFront:), ^(NSWindow *me, id any) { hide(me); });
	swap(window, @selector(orderFront:), ^(NSWindow *me, id any) { hide(me); });
	swap(window, @selector(orderFrontRegardless), ^(NSWindow *me) { hide(me); });
	swap(window, @selector(makeKeyWindow), ^(NSWindow *me) {});
}
