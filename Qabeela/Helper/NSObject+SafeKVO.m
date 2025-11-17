//
//  NSObject+SafeKVO.m
//  Qabeela
//
//  Created to safely handle KVO observer removal
//

#import "NSObject+SafeKVO.h"

@implementation NSObject (SafeKVO)

- (BOOL)safeRemoveObserver:(NSObject *)observer forKeyPath:(NSString *)keyPath {
    @try {
        [self removeObserver:observer forKeyPath:keyPath];
        return YES;
    }
    @catch (NSException *exception) {
        // Observer wasn't registered or was already removed
        NSLog(@"⚠️ SafeKVO: Failed to remove observer for keyPath '%@': %@", keyPath, exception.reason);
        return NO;
    }
}

@end

