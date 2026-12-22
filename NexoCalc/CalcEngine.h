#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface CalcEngine : NSObject

@property (nonatomic, copy, readonly) NSString *displayText;
@property (nonatomic, copy, readonly) NSString *expressionText;
@property (nonatomic, assign, readonly) BOOL hasMemory;
@property (nonatomic, assign, readonly) double memoryValue;
@property (nonatomic, assign) BOOL useDegrees;

- (void)inputDigit:(NSString *)digit;
- (void)inputDecimal;
- (void)inputBinaryOperator:(NSString *)op;
- (void)evaluate;
- (void)clearAll;
- (void)clearEntry;
- (void)backspace;
- (void)negate;
- (void)squareRoot;
- (void)percent;
- (void)reciprocal;

// Scientific functions
- (void)applyUnaryFunction:(NSString *)func;
- (void)inputConstant:(NSString *)constant;

// Memory operations
- (void)memoryClear;
- (void)memoryRecall;
- (void)memoryStore;
- (void)memoryAdd;
- (void)memorySubtract;

// Formatting helper
+ (NSString *)formatNumber:(double)value;

@end

NS_ASSUME_NONNULL_END
