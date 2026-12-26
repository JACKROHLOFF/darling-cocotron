// Copyright (C) 2026 Lubos Dolezel
//
// -init of a document class may return another object than its receiver, which is then gone. NSDocument's initializers have to go on with the object
// that they got, and must not destroy it when somebody else holds it, too.
// Build: clang -framework AppKit appkit-document-init-other-object.m
#import <AppKit/AppKit.h>
#include <stdio.h>

static int failures;
#define EXPECT(c) do { if (!(c)) { fprintf(stderr, "FAIL %d: %s\n", __LINE__, #c); failures++; } } while (0)

static id kept; // what the class holds on to by itself
static BOOL readable = YES;

@interface Exchanged : NSDocument { @public BOOL second; }
@end

@implementation Exchanged
- (id) init {
    static BOOL inside;
    if (inside) {
        if ((self = [super init]) != nil)
            second = YES;
        return self;
    }
    inside = YES;
    Exchanged *other = [[Exchanged alloc] init];
    inside = NO;
    [super init];
    [self release];
    [kept release];
    kept = [other retain];
    return other;
}
- (BOOL) readFromURL: (NSURL *) url ofType: (NSString *) type error: (NSError **) error { return readable; }
@end

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSURL *url = [NSURL fileURLWithPath: [NSTemporaryDirectory() stringByAppendingPathComponent: @"exchanged.txt"]];
        [@"text" writeToURL: url atomically: NO encoding: NSUTF8StringEncoding error: NULL];

        Exchanged *made = [[Exchanged alloc] initWithType: @"kind" error: NULL];
        EXPECT(made != nil && made == kept && made->second);
        EXPECT([[made fileType] isEqual: @"kind"]);
        [made release];

        Exchanged *read = [[Exchanged alloc] initWithContentsOfURL: url ofType: @"kind" error: NULL];
        EXPECT(read != nil && read == kept && read->second);
        EXPECT([[read fileType] isEqual: @"kind"] && [[read fileURL] isEqual: url]);
        [read release];

        Exchanged *again = [[Exchanged alloc] initForURL: url withContentsOfURL: url ofType: @"kind" error: NULL];
        EXPECT(again != nil && again == kept && again->second);
        EXPECT([[again fileType] isEqual: @"kind"] && [[again fileURL] isEqual: url]);
        [again release];

        // One that can't be read is given up, not destroyed under those who hold it.
        readable = NO;
        EXPECT([[Exchanged alloc] initWithContentsOfURL: url ofType: @"kind" error: NULL] == nil);
        EXPECT([[kept fileType] isEqual: @"kind"]);
        EXPECT([[Exchanged alloc] initForURL: url withContentsOfURL: url ofType: @"kind" error: NULL] == nil);
        EXPECT([[kept fileType] isEqual: @"kind"]);
        [[NSFileManager defaultManager] removeItemAtURL: url error: NULL];
    }
    if (failures == 0)
        puts("PASS appkit-document-init-other-object");
    return failures != 0;
}
