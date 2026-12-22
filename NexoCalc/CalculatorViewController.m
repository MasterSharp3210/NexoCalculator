#import "CalculatorViewController.h"
#import "CalcEngine.h"

typedef NS_ENUM(NSInteger, CalcMode) {
    CalcModeStandard = 0,
    CalcModeScientific = 1,
    CalcModeConverter = 2
};

@interface CalculatorViewController () <UITextFieldDelegate>
@property (nonatomic, strong) CalcEngine *engine;
@property (nonatomic, assign) CalcMode currentMode;

@property (nonatomic, strong) UILabel *expressionLabel;
@property (nonatomic, strong) UILabel *displayLabel;
@property (nonatomic, strong) UILabel *memoryIndicator;
@property (nonatomic, strong) UIButton *degRadButton;

@property (nonatomic, strong) NSArray<UIButton *> *tabButtons;
@property (nonatomic, strong) UIView *standardGrid;
@property (nonatomic, strong) UIView *scientificGrid;
@property (nonatomic, strong) UIView *converterView;
@property (nonatomic, strong) UIView *displayContainer;

// Converter state
@property (nonatomic, strong) UISegmentedControl *categoryControl;
@property (nonatomic, strong) UITextField *convInputField;
@property (nonatomic, strong) UILabel *convOutputLabel;
@property (nonatomic, strong) UIButton *fromUnitButton;
@property (nonatomic, strong) UIButton *toUnitButton;
@property (nonatomic, assign) NSInteger convCategoryIndex;
@property (nonatomic, assign) NSInteger fromUnitIndex;
@property (nonatomic, assign) NSInteger toUnitIndex;
@end

@implementation CalculatorViewController

- (UIColor *)bgColor {
    return [UIColor colorWithRed:0.106 green:0.106 blue:0.106 alpha:1.0]; // #1B1B1B
}

- (UIColor *)digitKeyColor {
    return [UIColor colorWithRed:0.208 green:0.208 blue:0.208 alpha:1.0]; // #353535
}

- (UIColor *)funcKeyColor {
    return [UIColor colorWithRed:0.157 green:0.157 blue:0.157 alpha:1.0]; // #282828
}

- (UIColor *)greenKeyColor {
    return [UIColor colorWithRed:0.498 green:0.729 blue:0.0 alpha:1.0]; // #7FBA00 (Windows 8.1 green)
}

- (UIColor *)highlightKeyColor {
    return [UIColor colorWithWhite:0.36 alpha:1.0];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.engine = [[CalcEngine alloc] init];
    self.currentMode = CalcModeStandard;
    self.convCategoryIndex = 0;
    self.fromUnitIndex = 0;
    self.toUnitIndex = 1;
    self.view.backgroundColor = [self bgColor];

    [self buildTopTabs];
    [self buildDisplayArea];
    [self buildStandardGrid];
    [self buildScientificGrid];
    [self buildConverterView];

    [self switchToMode:CalcModeStandard];
    [self updateDisplay];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (void)buildTopTabs {
    UIView *tabBar = [[UIView alloc] init];
    tabBar.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:tabBar];

    NSArray<NSString *> *titles = @[@"Standard", @"Scientific", @"Converter"];
    NSMutableArray<UIButton *> *buttons = [NSMutableArray array];
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.spacing = 24;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [tabBar addSubview:stack];

    for (NSInteger i = 0; i < titles.count; i++) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.tag = i;
        [btn setTitle:titles[i] forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightRegular];
        [btn setTitleColor:[UIColor colorWithWhite:0.55 alpha:1.0] forState:UIControlStateNormal];
        [btn addTarget:self action:@selector(tabTapped:) forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:btn];
        [buttons addObject:btn];
    }
    self.tabButtons = [buttons copy];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [tabBar.topAnchor constraintEqualToAnchor:safe.topAnchor constant:8],
        [tabBar.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [tabBar.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [tabBar.heightAnchor constraintEqualToConstant:40],
        [stack.leadingAnchor constraintEqualToAnchor:tabBar.leadingAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:tabBar.centerYAnchor]
    ]];
}

- (void)buildDisplayArea {
    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    container.backgroundColor = [UIColor colorWithRed:0.13 green:0.13 blue:0.13 alpha:1.0];
    container.layer.borderColor = [UIColor colorWithWhite:0.25 alpha:1.0].CGColor;
    container.layer.borderWidth = 1.0;
    [self.view addSubview:container];
    self.displayContainer = container;

    self.memoryIndicator = [[UILabel alloc] init];
    self.memoryIndicator.translatesAutoresizingMaskIntoConstraints = NO;
    self.memoryIndicator.text = @"M";
    self.memoryIndicator.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    self.memoryIndicator.textColor = [self greenKeyColor];
    self.memoryIndicator.hidden = YES;
    [container addSubview:self.memoryIndicator];

    self.degRadButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.degRadButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.degRadButton setTitle:@"DEG" forState:UIControlStateNormal];
    self.degRadButton.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [self.degRadButton setTitleColor:[UIColor colorWithWhite:0.85 alpha:1.0] forState:UIControlStateNormal];
    self.degRadButton.backgroundColor = [UIColor colorWithWhite:0.22 alpha:1.0];
    self.degRadButton.layer.cornerRadius = 4.0;
    self.degRadButton.contentEdgeInsets = UIEdgeInsetsMake(4, 10, 4, 10);
    [self.degRadButton addTarget:self action:@selector(toggleDegRad) forControlEvents:UIControlEventTouchUpInside];
    self.degRadButton.hidden = YES;
    [container addSubview:self.degRadButton];

    self.expressionLabel = [[UILabel alloc] init];
    self.expressionLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.expressionLabel.text = @"";
    self.expressionLabel.textAlignment = NSTextAlignmentRight;
    self.expressionLabel.font = [UIFont systemFontOfSize:22 weight:UIFontWeightLight];
    self.expressionLabel.textColor = [UIColor colorWithWhite:0.65 alpha:1.0];
    [container addSubview:self.expressionLabel];

    self.displayLabel = [[UILabel alloc] init];
    self.displayLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.displayLabel.text = @"0";
    self.displayLabel.textAlignment = NSTextAlignmentRight;
    self.displayLabel.font = [UIFont systemFontOfSize:78 weight:UIFontWeightThin];
    self.displayLabel.textColor = [UIColor whiteColor];
    self.displayLabel.adjustsFontSizeToFitWidth = YES;
    self.displayLabel.minimumScaleFactor = 0.35;
    [container addSubview:self.displayLabel];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [container.topAnchor constraintEqualToAnchor:safe.topAnchor constant:56],
        [container.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [container.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [container.heightAnchor constraintEqualToConstant:155],

        [self.memoryIndicator.topAnchor constraintEqualToAnchor:container.topAnchor constant:16],
        [self.memoryIndicator.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:20],

        [self.degRadButton.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-16],
        [self.degRadButton.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:20],

        [self.expressionLabel.topAnchor constraintEqualToAnchor:container.topAnchor constant:18],
        [self.expressionLabel.leadingAnchor constraintEqualToAnchor:self.memoryIndicator.trailingAnchor constant:12],
        [self.expressionLabel.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-24],

        [self.displayLabel.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-16],
        [self.displayLabel.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:24],
        [self.displayLabel.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-24]
    ]];
}

- (UIButton *)makeKeyWithTitle:(NSString *)title color:(UIColor *)color fontSize:(CGFloat)size {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:size weight:UIFontWeightLight];
    btn.backgroundColor = color;
    btn.translatesAutoresizingMaskIntoConstraints = NO;
    [btn addTarget:self action:@selector(keyDownHighlight:) forControlEvents:UIControlEventTouchDown];
    [btn addTarget:self action:@selector(keyUpUnhighlight:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [btn addTarget:self action:@selector(calcButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

- (void)keyDownHighlight:(UIButton *)sender {
    sender.alpha = 0.72;
}

- (void)keyUpUnhighlight:(UIButton *)sender {
    sender.alpha = 1.0;
}

- (void)buildStandardGrid {
    UIView *grid = [[UIView alloc] init];
    grid.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:grid];
    self.standardGrid = grid;

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [grid.topAnchor constraintEqualToAnchor:self.displayContainer.bottomAnchor constant:14],
        [grid.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [grid.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [grid.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-24]
    ]];

    NSArray<NSArray<NSString *> *> *rows = @[
        @[@"M", @"CE", @"C", @"⌫", @"÷"],
        @[@"±", @"7", @"8", @"9", @"×"],
        @[@"√", @"4", @"5", @"6", @"−"],
        @[@"%", @"1", @"2", @"3", @"+"],
        @[@"1/x", @"0", @".", @"="]
    ];

    UIStackView *outerStack = [[UIStackView alloc] init];
    outerStack.axis = UILayoutConstraintAxisVertical;
    outerStack.spacing = 4;
    outerStack.distribution = UIStackViewDistributionFillEqually;
    outerStack.translatesAutoresizingMaskIntoConstraints = NO;
    [grid addSubview:outerStack];

    [NSLayoutConstraint activateConstraints:@[
        [outerStack.topAnchor constraintEqualToAnchor:grid.topAnchor],
        [outerStack.leadingAnchor constraintEqualToAnchor:grid.leadingAnchor],
        [outerStack.trailingAnchor constraintEqualToAnchor:grid.trailingAnchor],
        [outerStack.bottomAnchor constraintEqualToAnchor:grid.bottomAnchor]
    ]];

    for (NSInteger r = 0; r < rows.count; r++) {
        NSArray<NSString *> *rowTitles = rows[r];
        if (r < 4) {
            UIStackView *rowStack = [[UIStackView alloc] init];
            rowStack.axis = UILayoutConstraintAxisHorizontal;
            rowStack.spacing = 4;
            rowStack.distribution = UIStackViewDistributionFillEqually;
            for (NSString *t in rowTitles) {
                BOOL isDigit = (t.length == 1 && isdigit([t characterAtIndex:0]));
                UIColor *bg = isDigit ? [self digitKeyColor] : [self funcKeyColor];
                CGFloat fs = isDigit ? 30.0 : 24.0;
                UIButton *btn = [self makeKeyWithTitle:t color:bg fontSize:fs];
                [rowStack addArrangedSubview:btn];
            }
            [outerStack addArrangedSubview:rowStack];
        } else {
            // Bottom row: 1/x (1x), 0 (2x), . (1x), = (1x)
            UIView *rowView = [[UIView alloc] init];
            UIButton *bRec = [self makeKeyWithTitle:@"1/x" color:[self funcKeyColor] fontSize:24.0];
            UIButton *bZero = [self makeKeyWithTitle:@"0" color:[self digitKeyColor] fontSize:30.0];
            UIButton *bDot = [self makeKeyWithTitle:@"." color:[self digitKeyColor] fontSize:30.0];
            UIButton *bEq = [self makeKeyWithTitle:@"=" color:[self greenKeyColor] fontSize:32.0];
            bEq.titleLabel.font = [UIFont systemFontOfSize:32 weight:UIFontWeightRegular];

            [rowView addSubview:bRec];
            [rowView addSubview:bZero];
            [rowView addSubview:bDot];
            [rowView addSubview:bEq];

            CGFloat gap = 4.0;
            [NSLayoutConstraint activateConstraints:@[
                [bRec.topAnchor constraintEqualToAnchor:rowView.topAnchor],
                [bRec.bottomAnchor constraintEqualToAnchor:rowView.bottomAnchor],
                [bRec.leadingAnchor constraintEqualToAnchor:rowView.leadingAnchor],

                [bZero.topAnchor constraintEqualToAnchor:rowView.topAnchor],
                [bZero.bottomAnchor constraintEqualToAnchor:rowView.bottomAnchor],
                [bZero.leadingAnchor constraintEqualToAnchor:bRec.trailingAnchor constant:gap],

                [bDot.topAnchor constraintEqualToAnchor:rowView.topAnchor],
                [bDot.bottomAnchor constraintEqualToAnchor:rowView.bottomAnchor],
                [bDot.leadingAnchor constraintEqualToAnchor:bZero.trailingAnchor constant:gap],

                [bEq.topAnchor constraintEqualToAnchor:rowView.topAnchor],
                [bEq.bottomAnchor constraintEqualToAnchor:rowView.bottomAnchor],
                [bEq.leadingAnchor constraintEqualToAnchor:bDot.trailingAnchor constant:gap],
                [bEq.trailingAnchor constraintEqualToAnchor:rowView.trailingAnchor],

                [bDot.widthAnchor constraintEqualToAnchor:bRec.widthAnchor],
                [bEq.widthAnchor constraintEqualToAnchor:bRec.widthAnchor],
                [bZero.widthAnchor constraintEqualToAnchor:bRec.widthAnchor multiplier:2.0 constant:gap]
            ]];
            [outerStack addArrangedSubview:rowView];
        }
    }
}

- (void)buildScientificGrid {
    UIView *grid = [[UIView alloc] init];
    grid.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:grid];
    self.scientificGrid = grid;

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [grid.topAnchor constraintEqualToAnchor:self.displayContainer.bottomAnchor constant:14],
        [grid.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [grid.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [grid.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-24]
    ]];

    NSArray<NSArray<NSString *> *> *rows = @[
        @[@"sin", @"cos", @"tan", @"M", @"CE", @"C", @"⌫", @"÷"],
        @[@"asin", @"acos", @"atan", @"±", @"7", @"8", @"9", @"×"],
        @[@"x²", @"x³", @"xʸ", @"√", @"4", @"5", @"6", @"−"],
        @[@"log", @"ln", @"eˣ", @"%", @"1", @"2", @"3", @"+"],
        @[@"10ˣ", @"n!", @"π", @"e", @"1/x", @"0", @".", @"="]
    ];

    UIStackView *outerStack = [[UIStackView alloc] init];
    outerStack.axis = UILayoutConstraintAxisVertical;
    outerStack.spacing = 4;
    outerStack.distribution = UIStackViewDistributionFillEqually;
    outerStack.translatesAutoresizingMaskIntoConstraints = NO;
    [grid addSubview:outerStack];

    [NSLayoutConstraint activateConstraints:@[
        [outerStack.topAnchor constraintEqualToAnchor:grid.topAnchor],
        [outerStack.leadingAnchor constraintEqualToAnchor:grid.leadingAnchor],
        [outerStack.trailingAnchor constraintEqualToAnchor:grid.trailingAnchor],
        [outerStack.bottomAnchor constraintEqualToAnchor:grid.bottomAnchor]
    ]];

    for (NSArray<NSString *> *rowTitles in rows) {
        UIStackView *rowStack = [[UIStackView alloc] init];
        rowStack.axis = UILayoutConstraintAxisHorizontal;
        rowStack.spacing = 4;
        rowStack.distribution = UIStackViewDistributionFillEqually;
        for (NSString *t in rowTitles) {
            BOOL isDigit = (t.length == 1 && isdigit([t characterAtIndex:0]));
            BOOL isEq = [t isEqualToString:@"="];
            UIColor *bg = isEq ? [self greenKeyColor] : (isDigit ? [self digitKeyColor] : [self funcKeyColor]);
            CGFloat fs = isDigit ? 26.0 : (t.length >= 3 ? 18.0 : 22.0);
            UIButton *btn = [self makeKeyWithTitle:t color:bg fontSize:fs];
            [rowStack addArrangedSubview:btn];
        }
        [outerStack addArrangedSubview:rowStack];
    }
}

#pragma mark - Converter

- (NSArray<NSString *> *)converterCategories {
    return @[@"Length", @"Mass", @"Temperature", @"Data", @"Speed"];
}

- (NSArray<NSString *> *)unitsForCategory:(NSInteger)cat {
    switch (cat) {
        case 0: return @[@"Meters", @"Kilometers", @"Centimeters", @"Inches", @"Feet", @"Miles"];
        case 1: return @[@"Kilograms", @"Grams", @"Pounds", @"Ounces"];
        case 2: return @[@"Celsius", @"Fahrenheit", @"Kelvin"];
        case 3: return @[@"Bytes", @"Kilobytes", @"Megabytes", @"Gigabytes", @"Terabytes"];
        case 4: return @[@"km/h", @"m/s", @"mph"];
        default: return @[@"Meters", @"Kilometers"];
    }
}

- (double)convertValue:(double)value category:(NSInteger)cat from:(NSInteger)fromIdx to:(NSInteger)toIdx {
    if (fromIdx == toIdx) return value;
    if (cat == 0) {
        // Length -> meters
        double factors[] = {1.0, 1000.0, 0.01, 0.0254, 0.3048, 1609.344};
        double meters = value * factors[fromIdx];
        return meters / factors[toIdx];
    } else if (cat == 1) {
        // Mass -> kg
        double factors[] = {1.0, 0.001, 0.45359237, 0.0283495231};
        double kg = value * factors[fromIdx];
        return kg / factors[toIdx];
    } else if (cat == 2) {
        // Temperature -> C
        double celsius = value;
        if (fromIdx == 1) celsius = (value - 32.0) * 5.0 / 9.0;
        else if (fromIdx == 2) celsius = value - 273.15;
        if (toIdx == 0) return celsius;
        if (toIdx == 1) return (celsius * 9.0 / 5.0) + 32.0;
        return celsius + 273.15;
    } else if (cat == 3) {
        // Data -> bytes (1024 base)
        double factors[] = {1.0, 1024.0, 1048576.0, 1073741824.0, 1099511627776.0};
        double bytes = value * factors[fromIdx];
        return bytes / factors[toIdx];
    } else if (cat == 4) {
        // Speed -> m/s
        double factors[] = {1.0 / 3.6, 1.0, 0.44704};
        double ms = value * factors[fromIdx];
        return ms / factors[toIdx];
    }
    return value;
}

- (void)buildConverterView {
    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    container.backgroundColor = [UIColor colorWithRed:0.13 green:0.13 blue:0.13 alpha:1.0];
    container.layer.borderColor = [UIColor colorWithWhite:0.25 alpha:1.0].CGColor;
    container.layer.borderWidth = 1.0;
    [self.view addSubview:container];
    self.converterView = container;

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [container.topAnchor constraintEqualToAnchor:safe.topAnchor constant:56],
        [container.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [container.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [container.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-24]
    ]];

    self.categoryControl = [[UISegmentedControl alloc] initWithItems:[self converterCategories]];
    self.categoryControl.translatesAutoresizingMaskIntoConstraints = NO;
    self.categoryControl.selectedSegmentIndex = 0;
    self.categoryControl.tintColor = [self greenKeyColor];
    [self.categoryControl setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor],
                                                   NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightMedium]}
                                        forState:UIControlStateNormal];
    [self.categoryControl addTarget:self action:@selector(converterCategoryChanged:) forControlEvents:UIControlEventValueChanged];
    [container addSubview:self.categoryControl];

    UILabel *fromTitle = [[UILabel alloc] init];
    fromTitle.translatesAutoresizingMaskIntoConstraints = NO;
    fromTitle.text = @"FROM";
    fromTitle.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    fromTitle.textColor = [UIColor colorWithWhite:0.6 alpha:1.0];
    [container addSubview:fromTitle];

    self.fromUnitButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.fromUnitButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.fromUnitButton.backgroundColor = [self digitKeyColor];
    [self.fromUnitButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.fromUnitButton.titleLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightMedium];
    self.fromUnitButton.contentEdgeInsets = UIEdgeInsetsMake(12, 18, 12, 18);
    self.fromUnitButton.tag = 0;
    [self.fromUnitButton addTarget:self action:@selector(pickUnitTapped:) forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:self.fromUnitButton];

    self.convInputField = [[UITextField alloc] init];
    self.convInputField.translatesAutoresizingMaskIntoConstraints = NO;
    self.convInputField.text = @"1";
    self.convInputField.keyboardType = UIKeyboardTypeDecimalPad;
    self.convInputField.textColor = [UIColor whiteColor];
    self.convInputField.font = [UIFont systemFontOfSize:46 weight:UIFontWeightThin];
    self.convInputField.textAlignment = NSTextAlignmentRight;
    self.convInputField.backgroundColor = [self funcKeyColor];
    self.convInputField.layer.borderColor = [UIColor colorWithWhite:0.28 alpha:1.0].CGColor;
    self.convInputField.layer.borderWidth = 1.0;
    self.convInputField.delegate = self;
    [self.convInputField addTarget:self action:@selector(updateConversion) forControlEvents:UIControlEventEditingChanged];
    UIView *padRight = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 16, 1)];
    self.convInputField.rightView = padRight;
    self.convInputField.rightViewMode = UITextFieldViewModeAlways;
    [container addSubview:self.convInputField];

    UIButton *swapBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    swapBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [swapBtn setTitle:@"⇅  Swap Units" forState:UIControlStateNormal];
    swapBtn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    [swapBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    swapBtn.backgroundColor = [self greenKeyColor];
    swapBtn.contentEdgeInsets = UIEdgeInsetsMake(10, 22, 10, 22);
    [swapBtn addTarget:self action:@selector(swapUnitsTapped) forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:swapBtn];

    UILabel *toTitle = [[UILabel alloc] init];
    toTitle.translatesAutoresizingMaskIntoConstraints = NO;
    toTitle.text = @"TO";
    toTitle.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
    toTitle.textColor = [UIColor colorWithWhite:0.6 alpha:1.0];
    [container addSubview:toTitle];

    self.toUnitButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.toUnitButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.toUnitButton.backgroundColor = [self digitKeyColor];
    [self.toUnitButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.toUnitButton.titleLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightMedium];
    self.toUnitButton.contentEdgeInsets = UIEdgeInsetsMake(12, 18, 12, 18);
    self.toUnitButton.tag = 1;
    [self.toUnitButton addTarget:self action:@selector(pickUnitTapped:) forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:self.toUnitButton];

    self.convOutputLabel = [[UILabel alloc] init];
    self.convOutputLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.convOutputLabel.text = @"0.001";
    self.convOutputLabel.textColor = [self greenKeyColor];
    self.convOutputLabel.font = [UIFont systemFontOfSize:52 weight:UIFontWeightThin];
    self.convOutputLabel.textAlignment = NSTextAlignmentRight;
    self.convOutputLabel.adjustsFontSizeToFitWidth = YES;
    self.convOutputLabel.minimumScaleFactor = 0.4;
    [container addSubview:self.convOutputLabel];

    [NSLayoutConstraint activateConstraints:@[
        [self.categoryControl.topAnchor constraintEqualToAnchor:container.topAnchor constant:24],
        [self.categoryControl.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:28],
        [self.categoryControl.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-28],
        [self.categoryControl.heightAnchor constraintEqualToConstant:40],

        [fromTitle.topAnchor constraintEqualToAnchor:self.categoryControl.bottomAnchor constant:44],
        [fromTitle.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:28],

        [self.fromUnitButton.topAnchor constraintEqualToAnchor:fromTitle.bottomAnchor constant:10],
        [self.fromUnitButton.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:28],
        [self.fromUnitButton.widthAnchor constraintGreaterThanOrEqualToConstant:190],

        [self.convInputField.centerYAnchor constraintEqualToAnchor:self.fromUnitButton.centerYAnchor],
        [self.convInputField.leadingAnchor constraintEqualToAnchor:self.fromUnitButton.trailingAnchor constant:20],
        [self.convInputField.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-28],
        [self.convInputField.heightAnchor constraintEqualToConstant:72],

        [swapBtn.topAnchor constraintEqualToAnchor:self.convInputField.bottomAnchor constant:36],
        [swapBtn.centerXAnchor constraintEqualToAnchor:container.centerXAnchor],

        [toTitle.topAnchor constraintEqualToAnchor:swapBtn.bottomAnchor constant:36],
        [toTitle.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:28],

        [self.toUnitButton.topAnchor constraintEqualToAnchor:toTitle.bottomAnchor constant:10],
        [self.toUnitButton.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:28],
        [self.toUnitButton.widthAnchor constraintGreaterThanOrEqualToConstant:190],

        [self.convOutputLabel.centerYAnchor constraintEqualToAnchor:self.toUnitButton.centerYAnchor],
        [self.convOutputLabel.leadingAnchor constraintEqualToAnchor:self.toUnitButton.trailingAnchor constant:20],
        [self.convOutputLabel.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-28]
    ]];

    [self updateConversion];
}

- (void)converterCategoryChanged:(UISegmentedControl *)sender {
    self.convCategoryIndex = sender.selectedSegmentIndex;
    self.fromUnitIndex = 0;
    self.toUnitIndex = 1;
    [self updateConversion];
}

- (void)swapUnitsTapped {
    NSInteger tmp = self.fromUnitIndex;
    self.fromUnitIndex = self.toUnitIndex;
    self.toUnitIndex = tmp;
    [self updateConversion];
}

- (void)pickUnitTapped:(UIButton *)sender {
    NSArray<NSString *> *units = [self unitsForCategory:self.convCategoryIndex];
    BOOL isFrom = (sender.tag == 0);
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:(isFrom ? @"Convert From" : @"Convert To")
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSInteger i = 0; i < units.count; i++) {
        UIAlertAction *act = [UIAlertAction actionWithTitle:units[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
            if (isFrom) self.fromUnitIndex = i;
            else self.toUnitIndex = i;
            [self updateConversion];
        }];
        [sheet addAction:act];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = sender;
    sheet.popoverPresentationController.sourceRect = sender.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)updateConversion {
    NSArray<NSString *> *units = [self unitsForCategory:self.convCategoryIndex];
    if (self.fromUnitIndex >= units.count) self.fromUnitIndex = 0;
    if (self.toUnitIndex >= units.count) self.toUnitIndex = 1;
    [self.fromUnitButton setTitle:[NSString stringWithFormat:@"%@ ▾", units[self.fromUnitIndex]] forState:UIControlStateNormal];
    [self.toUnitButton setTitle:[NSString stringWithFormat:@"%@ ▾", units[self.toUnitIndex]] forState:UIControlStateNormal];

    double inputVal = [[self.convInputField.text stringByReplacingOccurrencesOfString:@"," withString:@"."] doubleValue];
    double outputVal = [self convertValue:inputVal category:self.convCategoryIndex from:self.fromUnitIndex to:self.toUnitIndex];
    self.convOutputLabel.text = [CalcEngine formatNumber:outputVal];
}

#pragma mark - Mode Switching & Actions

- (void)tabTapped:(UIButton *)sender {
    [self.view endEditing:YES];
    [self switchToMode:(CalcMode)sender.tag];
}

- (void)switchToMode:(CalcMode)mode {
    self.currentMode = mode;
    for (UIButton *btn in self.tabButtons) {
        BOOL active = (btn.tag == mode);
        [btn setTitleColor:(active ? [UIColor whiteColor] : [UIColor colorWithWhite:0.55 alpha:1.0]) forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:17 weight:(active ? UIFontWeightSemibold : UIFontWeightRegular)];
    }
    self.displayContainer.hidden = (mode == CalcModeConverter);
    self.standardGrid.hidden = (mode != CalcModeStandard);
    self.scientificGrid.hidden = (mode != CalcModeScientific);
    self.converterView.hidden = (mode != CalcModeConverter);
    self.degRadButton.hidden = (mode != CalcModeScientific);
}

- (void)toggleDegRad {
    self.engine.useDegrees = !self.engine.useDegrees;
    [self.degRadButton setTitle:(self.engine.useDegrees ? @"DEG" : @"RAD") forState:UIControlStateNormal];
}

- (void)showMemoryMenuFrom:(UIButton *)sender {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Memory"
                                                                   message:[NSString stringWithFormat:@"Stored: %@", [CalcEngine formatNumber:self.engine.memoryValue]]
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"MS (Memory Store)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self.engine memoryStore];
        [self updateDisplay];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"MR (Memory Recall)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self.engine memoryRecall];
        [self updateDisplay];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"M+ (Memory Add)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self.engine memoryAdd];
        [self updateDisplay];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"M− (Memory Subtract)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self.engine memorySubtract];
        [self updateDisplay];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"MC (Memory Clear)" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        [self.engine memoryClear];
        [self updateDisplay];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = sender;
    sheet.popoverPresentationController.sourceRect = sender.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)calcButtonTapped:(UIButton *)sender {
    NSString *title = [sender titleForState:UIControlStateNormal];
    if (!title) return;

    if (title.length == 1 && isdigit([title characterAtIndex:0])) {
        [self.engine inputDigit:title];
    } else if ([title isEqualToString:@"."]) {
        [self.engine inputDecimal];
    } else if ([title isEqualToString:@"C"]) {
        [self.engine clearAll];
    } else if ([title isEqualToString:@"CE"]) {
        [self.engine clearEntry];
    } else if ([title isEqualToString:@"⌫"]) {
        [self.engine backspace];
    } else if ([title isEqualToString:@"±"]) {
        [self.engine negate];
    } else if ([title isEqualToString:@"%"]) {
        [self.engine percent];
    } else if ([title isEqualToString:@"="]) {
        [self.engine evaluate];
    } else if ([title isEqualToString:@"M"]) {
        [self showMemoryMenuFrom:sender];
        return;
    } else if ([title isEqualToString:@"+"] || [title isEqualToString:@"−"] ||
               [title isEqualToString:@"×"] || [title isEqualToString:@"÷"] ||
               [title isEqualToString:@"xʸ"]) {
        [self.engine inputBinaryOperator:title];
    } else if ([title isEqualToString:@"π"] || [title isEqualToString:@"e"]) {
        [self.engine inputConstant:title];
    } else {
        [self.engine applyUnaryFunction:title];
    }

    [self updateDisplay];
}

- (void)updateDisplay {
    self.displayLabel.text = self.engine.displayText;
    self.expressionLabel.text = self.engine.expressionText;
    self.memoryIndicator.hidden = !self.engine.hasMemory;
}

@end
