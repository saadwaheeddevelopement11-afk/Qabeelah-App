//
//  NSObject+SafeKVO.h
//  Qabeela
//
//  Created to safely handle KVO observer removal
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSObject (SafeKVO)

/// Safely removes an observer for a key path, catching any NSException
/// @param observer The observer to remove
/// @param keyPath The key path to stop observing
/// @return YES if observer was successfully removed, NO if it wasn't registered or an exception occurred
- (BOOL)safeRemoveObserver:(NSObject *)observer forKeyPath:(NSString *)keyPath;

@end

NS_ASSUME_NONNULL_END

