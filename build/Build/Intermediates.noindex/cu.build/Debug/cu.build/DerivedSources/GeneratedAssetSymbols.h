#import <Foundation/Foundation.h>

#if __has_attribute(swift_private)
#define AC_SWIFT_PRIVATE __attribute__((swift_private))
#else
#define AC_SWIFT_PRIVATE
#endif

/// The resource bundle ID.
static NSString * const ACBundleID AC_SWIFT_PRIVATE = @"com.yokai.cu";

/// The "Cyber Blue" asset catalog color resource.
static NSString * const ACColorNameCyberBlue AC_SWIFT_PRIVATE = @"Cyber Blue";

/// The "Ember Red" asset catalog color resource.
static NSString * const ACColorNameEmberRed AC_SWIFT_PRIVATE = @"Ember Red";

/// The "Gold Dust " asset catalog color resource.
static NSString * const ACColorNameGoldDust AC_SWIFT_PRIVATE = @"Gold Dust ";

/// The "Neon Orange" asset catalog color resource.
static NSString * const ACColorNameNeonOrange AC_SWIFT_PRIVATE = @"Neon Orange";

/// The "Rose Quartz" asset catalog color resource.
static NSString * const ACColorNameRoseQuartz AC_SWIFT_PRIVATE = @"Rose Quartz";

#undef AC_SWIFT_PRIVATE
