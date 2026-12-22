#import "CalcEngine.h"
#import <math.h>

@interface CalcEngine ()
@property (nonatomic, copy) NSString *displayText;
@property (nonatomic, copy) NSString *expressionText;
@property (nonatomic, assign) BOOL hasMemory;
@property (nonatomic, assign) double memoryValue;

@property (nonatomic, assign) double accumulator;
@property (nonatomic, copy, nullable) NSString *pendingOperator;
@property (nonatomic, assign) BOOL startNewNumber;
@property (nonatomic, assign) BOOL errorState;
@property (nonatomic, assign) double lastOperand;
@property (nonatomic, copy, nullable) NSString *lastOperator;
@end

@implementation CalcEngine

- (instancetype)init {
    self = [super init];
    if (self) {
        _displayText = @"0";
        _expressionText = @"";
        _hasMemory = NO;
        _memoryValue = 0.0;
        _useDegrees = YES;
        _startNewNumber = YES;
        _errorState = NO;
    }
    return self;
}

+ (NSString *)formatNumber:(double)value {
    if (isnan(value) || isinf(value)) {
        return @"Error";
    }
    if (fabs(value) < 1e-15) {
        value = 0.0;
    }
    NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.usesGroupingSeparator = NO;
    if ((fabs(value) >= 1e12) || (value != 0.0 && fabs(value) < 1e-9)) {
        formatter.numberStyle = NSNumberFormatterScientificStyle;
        formatter.maximumSignificantDigits = 10;
        return [formatter stringFromNumber:@(value)] ?: @"0";
    }
    formatter.numberStyle = NSNumberFormatterDecimalStyle;
    formatter.maximumFractionDigits = 10;
    formatter.minimumFractionDigits = 0;
    NSString *result = [formatter stringFromNumber:@(value)];
    return result ?: @"0";
}

- (double)currentValue {
    if (self.errorState) {
        return 0.0;
    }
    return [self.displayText doubleValue];
}

- (void)setError:(NSString *)message {
    self.displayText = message;
    self.expressionText = @"";
    self.pendingOperator = nil;
    self.lastOperator = nil;
    self.startNewNumber = YES;
    self.errorState = YES;
}

- (void)resetIfError {
    if (self.errorState) {
        self.errorState = NO;
        self.displayText = @"0";
        self.expressionText = @"";
        self.accumulator = 0.0;
        self.pendingOperator = nil;
        self.startNewNumber = YES;
    }
}

- (void)inputDigit:(NSString *)digit {
    [self resetIfError];
    if (self.startNewNumber || [self.displayText isEqualToString:@"0"]) {
        self.displayText = digit;
        self.startNewNumber = NO;
    } else if ([self.displayText isEqualToString:@"-0"]) {
        self.displayText = [@"-" stringByAppendingString:digit];
        self.startNewNumber = NO;
    } else if (self.displayText.length < 18) {
        self.displayText = [self.displayText stringByAppendingString:digit];
    }
}

- (void)inputDecimal {
    [self resetIfError];
    if (self.startNewNumber) {
        self.displayText = @"0.";
        self.startNewNumber = NO;
    } else if ([self.displayText rangeOfString:@"."].location == NSNotFound) {
        self.displayText = [self.displayText stringByAppendingString:@"."];
    }
}

- (double)performBinaryOp:(NSString *)op lhs:(double)lhs rhs:(double)rhs error:(BOOL *)hadError {
    *hadError = NO;
    if ([op isEqualToString:@"+"]) {
        return lhs + rhs;
    } else if ([op isEqualToString:@"-"] || [op isEqualToString:@"−"]) {
        return lhs - rhs;
    } else if ([op isEqualToString:@"×"] || [op isEqualToString:@"*"]) {
        return lhs * rhs;
    } else if ([op isEqualToString:@"÷"] || [op isEqualToString:@"/"]) {
        if (rhs == 0.0) {
            *hadError = YES;
            return 0.0;
        }
        return lhs / rhs;
    } else if ([op isEqualToString:@"xʸ"]) {
        double res = pow(lhs, rhs);
        if (isnan(res) || isinf(res)) {
            *hadError = YES;
            return 0.0;
        }
        return res;
    } else if ([op isEqualToString:@"mod"]) {
        if (rhs == 0.0) {
            *hadError = YES;
            return 0.0;
        }
        return fmod(lhs, rhs);
    }
    return rhs;
}

- (void)inputBinaryOperator:(NSString *)op {
    [self resetIfError];
    double value = [self currentValue];
    if (self.pendingOperator != nil && !self.startNewNumber) {
        BOOL hadError = NO;
        double result = [self performBinaryOp:self.pendingOperator lhs:self.accumulator rhs:value error:&hadError];
        if (hadError) {
            [self setError:@"Cannot divide by zero"];
            return;
        }
        self.accumulator = result;
        self.displayText = [CalcEngine formatNumber:result];
    } else {
        self.accumulator = value;
    }
    self.pendingOperator = op;
    self.lastOperator = nil;
    self.startNewNumber = YES;
    NSString *opSymbol = [op isEqualToString:@"xʸ"] ? @"^" : op;
    self.expressionText = [NSString stringWithFormat:@"%@ %@", [CalcEngine formatNumber:self.accumulator], opSymbol];
}

- (void)evaluate {
    if (self.errorState) {
        [self clearAll];
        return;
    }
    double value = [self currentValue];
    if (self.pendingOperator != nil) {
        NSString *op = self.pendingOperator;
        double lhs = self.accumulator;
        double rhs = value;
        BOOL hadError = NO;
        double result = [self performBinaryOp:op lhs:lhs rhs:rhs error:&hadError];
        if (hadError) {
            [self setError:@"Cannot divide by zero"];
            return;
        }
        NSString *opSymbol = [op isEqualToString:@"xʸ"] ? @"^" : op;
        self.expressionText = [NSString stringWithFormat:@"%@ %@ %@ =",
                               [CalcEngine formatNumber:lhs], opSymbol, [CalcEngine formatNumber:rhs]];
        self.displayText = [CalcEngine formatNumber:result];
        self.accumulator = result;
        self.lastOperator = op;
        self.lastOperand = rhs;
        self.pendingOperator = nil;
        self.startNewNumber = YES;
    } else if (self.lastOperator != nil) {
        NSString *op = self.lastOperator;
        double lhs = value;
        double rhs = self.lastOperand;
        BOOL hadError = NO;
        double result = [self performBinaryOp:op lhs:lhs rhs:rhs error:&hadError];
        if (hadError) {
            [self setError:@"Cannot divide by zero"];
            return;
        }
        NSString *opSymbol = [op isEqualToString:@"xʸ"] ? @"^" : op;
        self.expressionText = [NSString stringWithFormat:@"%@ %@ %@ =",
                               [CalcEngine formatNumber:lhs], opSymbol, [CalcEngine formatNumber:rhs]];
        self.displayText = [CalcEngine formatNumber:result];
        self.accumulator = result;
        self.startNewNumber = YES;
    }
}

- (void)clearAll {
    self.displayText = @"0";
    self.expressionText = @"";
    self.accumulator = 0.0;
    self.pendingOperator = nil;
    self.lastOperator = nil;
    self.startNewNumber = YES;
    self.errorState = NO;
}

- (void)clearEntry {
    if (self.errorState) {
        [self clearAll];
        return;
    }
    self.displayText = @"0";
    self.startNewNumber = YES;
}

- (void)backspace {
    if (self.errorState) {
        [self clearAll];
        return;
    }
    if (self.startNewNumber) {
        return;
    }
    if (self.displayText.length <= 1 ||
        (self.displayText.length == 2 && [self.displayText hasPrefix:@"-"])) {
        self.displayText = @"0";
        self.startNewNumber = YES;
    } else {
        self.displayText = [self.displayText substringToIndex:self.displayText.length - 1];
    }
}

- (void)negate {
    [self resetIfError];
    double value = [self currentValue];
    if (value == 0.0) {
        return;
    }
    self.displayText = [CalcEngine formatNumber:-value];
}

- (void)squareRoot {
    [self applyUnaryFunction:@"√"];
}

- (void)percent {
    [self resetIfError];
    double value = [self currentValue];
    double result = 0.0;
    if (self.pendingOperator != nil &&
        ([self.pendingOperator isEqualToString:@"+"] || [self.pendingOperator isEqualToString:@"−"] || [self.pendingOperator isEqualToString:@"-"])) {
        result = self.accumulator * (value / 100.0);
    } else {
        result = value / 100.0;
    }
    self.displayText = [CalcEngine formatNumber:result];
    self.startNewNumber = YES;
}

- (void)reciprocal {
    [self applyUnaryFunction:@"1/x"];
}

- (double)factorialOf:(double)n error:(BOOL *)hadError {
    *hadError = NO;
    if (n < 0 || floor(n) != n || n > 170) {
        *hadError = YES;
        return 0.0;
    }
    double result = 1.0;
    for (int i = 2; i <= (int)n; i++) {
        result *= (double)i;
    }
    return result;
}

- (void)applyUnaryFunction:(NSString *)func {
    [self resetIfError];
    double x = [self currentValue];
    double result = x;
    double angle = self.useDegrees ? (x * M_PI / 180.0) : x;
    BOOL hadError = NO;
    NSString *label = func;

    if ([func isEqualToString:@"√"]) {
        if (x < 0) { hadError = YES; } else { result = sqrt(x); }
        label = [NSString stringWithFormat:@"√(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"1/x"]) {
        if (x == 0) { hadError = YES; } else { result = 1.0 / x; }
        label = [NSString stringWithFormat:@"1/(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"x²"]) {
        result = x * x;
        label = [NSString stringWithFormat:@"sqr(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"x³"]) {
        result = x * x * x;
        label = [NSString stringWithFormat:@"cube(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"sin"]) {
        result = sin(angle);
        label = [NSString stringWithFormat:@"sin(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"cos"]) {
        result = cos(angle);
        label = [NSString stringWithFormat:@"cos(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"tan"]) {
        if (self.useDegrees && fmod(fabs(x), 180.0) == 90.0) {
            hadError = YES;
        } else {
            result = tan(angle);
        }
        label = [NSString stringWithFormat:@"tan(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"asin"]) {
        if (x < -1.0 || x > 1.0) { hadError = YES; }
        else { result = self.useDegrees ? (asin(x) * 180.0 / M_PI) : asin(x); }
        label = [NSString stringWithFormat:@"asin(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"acos"]) {
        if (x < -1.0 || x > 1.0) { hadError = YES; }
        else { result = self.useDegrees ? (acos(x) * 180.0 / M_PI) : acos(x); }
        label = [NSString stringWithFormat:@"acos(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"atan"]) {
        result = self.useDegrees ? (atan(x) * 180.0 / M_PI) : atan(x);
        label = [NSString stringWithFormat:@"atan(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"log"]) {
        if (x <= 0) { hadError = YES; } else { result = log10(x); }
        label = [NSString stringWithFormat:@"log(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"ln"]) {
        if (x <= 0) { hadError = YES; } else { result = log(x); }
        label = [NSString stringWithFormat:@"ln(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"eˣ"]) {
        result = exp(x);
        label = [NSString stringWithFormat:@"e^(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"10ˣ"]) {
        result = pow(10.0, x);
        label = [NSString stringWithFormat:@"10^(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"n!"]) {
        result = [self factorialOf:x error:&hadError];
        label = [NSString stringWithFormat:@"fact(%@)", [CalcEngine formatNumber:x]];
    } else if ([func isEqualToString:@"|x|"]) {
        result = fabs(x);
        label = [NSString stringWithFormat:@"|%@|", [CalcEngine formatNumber:x]];
    }

    if (hadError || isnan(result) || isinf(result)) {
        [self setError:@"Invalid input"];
        return;
    }

    self.displayText = [CalcEngine formatNumber:result];
    if (self.pendingOperator == nil) {
        self.expressionText = label;
    }
    self.startNewNumber = YES;
}

- (void)inputConstant:(NSString *)constant {
    [self resetIfError];
    if ([constant isEqualToString:@"π"]) {
        self.displayText = [CalcEngine formatNumber:M_PI];
    } else if ([constant isEqualToString:@"e"]) {
        self.displayText = [CalcEngine formatNumber:M_E];
    }
    self.startNewNumber = YES;
}

#pragma mark - Memory

- (void)memoryClear {
    self.memoryValue = 0.0;
    self.hasMemory = NO;
}

- (void)memoryRecall {
    if (!self.hasMemory) return;
    [self resetIfError];
    self.displayText = [CalcEngine formatNumber:self.memoryValue];
    self.startNewNumber = YES;
}

- (void)memoryStore {
    [self resetIfError];
    self.memoryValue = [self currentValue];
    self.hasMemory = YES;
    self.startNewNumber = YES;
}

- (void)memoryAdd {
    [self resetIfError];
    self.memoryValue += [self currentValue];
    self.hasMemory = YES;
    self.startNewNumber = YES;
}

- (void)memorySubtract {
    [self resetIfError];
    self.memoryValue -= [self currentValue];
    self.hasMemory = YES;
    self.startNewNumber = YES;
}

@end
