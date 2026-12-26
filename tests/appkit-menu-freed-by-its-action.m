// Copyright (C) 2026 Lubos Dolezel
//
// The action of an item may build the menu above anew and so give up the menu that the item stands in. That menu is still named in NSMenuDidSendActionNotification,
// so it has to live until then. An application that fills its menus in menuNeedsUpdate: does this.
#import <AppKit/AppKit.h>
#include <stdio.h>

static int failures, alive;
#define EXPECT(c) do { if (!(c)) { fprintf(stderr, "FAIL %d: %s\n", __LINE__, #c); failures++; } } while (0)

@interface CountedMenu : NSMenu
@end
@implementation CountedMenu
- (id) initWithTitle: (NSString *) title { if ((self = [super initWithTitle: title]) != nil) alive++; return self; }
- (void) dealloc { alive--; [super dealloc]; }
@end

@interface Target : NSObject { @public NSMenu *top; int acted, told, aliveThen; }
@end
@implementation Target
- (void) act: (id) sender { acted++; [top removeAllItems]; }
- (void) sent: (NSNotification *) note { told++; aliveThen = alive; EXPECT([[(NSMenu *) [note object] title] isEqual: @"below"]); }
@end

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        Target *target = [[Target alloc] init];
        NSMenu *below;

        target->top = [[NSMenu alloc] initWithTitle: @"top"];
        @autoreleasepool {
            NSMenuItem *over = [target->top addItemWithTitle: @"over" action: NULL keyEquivalent: @""];
            below = [[CountedMenu alloc] initWithTitle: @"below"];
            NSMenuItem *item = [below addItemWithTitle: @"item" action: @selector(act:) keyEquivalent: @""];
            [item setTarget: target];
            [over setSubmenu: below];
            [below release];
        }
        [[NSNotificationCenter defaultCenter] addObserver: target selector: @selector(sent:) name: NSMenuDidSendActionNotification object: nil];
        EXPECT(alive == 1);
        @autoreleasepool { [below performActionForItemAtIndex: 0]; }
        EXPECT(target->acted == 1);
        EXPECT(target->told == 1);
        EXPECT(target->aliveThen == 1);
        EXPECT(alive == 0); // and no longer than that
    }
    if (failures == 0) puts("PASS");
    return failures != 0;
}
