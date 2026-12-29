//
//  UITableViewController+JDUIUpdates.m
//
//  Created by Johannes Dörr on 17.08.14.
//  Copyright (c) 2014 Johannes Dörr. All rights reserved.
//

#import "UITableViewController+JDUIUpdates.h"
#import <JDBindings/NSObject+JDOneWayBinding.h>
#import <objc/runtime.h>
#import <BlocksKit/NSObject+BKBlockExecution.h>


static char bindingsEndWithReuseKey;
static char endedCellsKey;


// Cells that are no longer displayed keep their bindings until they are used for another row
@interface UITableViewCell (JDUIUpdates)

@property (nonatomic, assign) BOOL jd_UIUpdates_bindingsEndWithReuse;

@end


@implementation UITableViewCell (JDUIUpdates)

+ (void)load
{
    Method original, swizzled;
    original = class_getInstanceMethod(self, @selector(prepareForReuse));
    swizzled = class_getInstanceMethod(self, @selector(jd_UIUpdates_prepareForReuse));
    method_exchangeImplementations(original, swizzled);
}

- (void)jd_UIUpdates_prepareForReuse
{
    if (self.jd_UIUpdates_bindingsEndWithReuse) {
        [self removeAllBindings];
        self.jd_UIUpdates_bindingsEndWithReuse = FALSE;
    }
    [self jd_UIUpdates_prepareForReuse];
}

- (BOOL)jd_UIUpdates_bindingsEndWithReuse
{
    return [objc_getAssociatedObject(self, &bindingsEndWithReuseKey) boolValue];
}

- (void)setJd_UIUpdates_bindingsEndWithReuse:(BOOL)bindingsEndWithReuse
{
    objc_setAssociatedObject(self, &bindingsEndWithReuseKey, bindingsEndWithReuse ? @TRUE : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@end


@implementation UITableViewController (JDUIUpdates)

//+ (void)load
//{
//    Method original, swizzled;
//    original = class_getInstanceMethod(self, NSSelectorFromString(@"dealloc"));
//    swizzled = class_getInstanceMethod(self, @selector(jd_UIUpdates_dealloc));
//    method_exchangeImplementations(original, swizzled);
//}

- (void)jd_UIUpdates_activateUIUpdates
{
    [super jd_UIUpdates_activateUIUpdates];
    NSArray *indexPaths = [self.tableView indexPathsForSelectedRows];
    [self.tableView reloadData];

    for (NSIndexPath *indexPath in indexPaths) {
        [self.tableView selectRowAtIndexPath:indexPath animated:FALSE scrollPosition:UITableViewScrollPositionNone];
    }

    BOOL shouldClearSelectionOnViewWillAppear = self.clearsSelectionOnViewWillAppear;
    if (self.clearsSelectionOnViewWillAppear && self.transitionCoordinator != nil) {
        self.clearsSelectionOnViewWillAppear = false;
        [self.transitionCoordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext>  _Nonnull context) {
            // It would be best to perform the animation here, but selectRowAtIndexPath seems not to be done somehow, and the
        } completion:^(id<UIViewControllerTransitionCoordinatorContext>  _Nonnull context) {
            NSArray *indexPaths = [self.tableView indexPathsForSelectedRows];
            for (NSIndexPath *indexPath in indexPaths) {
                [self.tableView deselectRowAtIndexPath:indexPath animated:TRUE];
            }
            self.clearsSelectionOnViewWillAppear = shouldClearSelectionOnViewWillAppear;
        }];
    }
}

- (void)jd_UIUpdates_deactivateUIUpdates
{
    [super jd_UIUpdates_deactivateUIUpdates];
    [self removeBindingsFromVisibleCells];
    // The transforms of the bindings can retain this view controller, so they must not stay in the cells
    NSHashTable *endedCells = objc_getAssociatedObject(self, &endedCellsKey);
    for (UITableViewCell *cell in endedCells.allObjects) {
        [cell removeAllBindings];
    }
    [endedCells removeAllObjects];
}

//- (void)jd_UIUpdates_dealloc
//{
//    [self removeBindingsFromVisibleCells];
//    [self jd_UIUpdates_dealloc];
//}

- (void)removeBindingsFromVisibleCells
{
//    NSLog(@"remove bindings: %@", self.tableView.indexPathsForVisibleRows.description);
    for (UITableViewCell *cell in self.tableView.visibleCells) {
        [cell removeAllBindings];
    }
}

- (void)tableView:(UITableView *)tableView didEndDisplayingCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath
{
    if (!self.uiUpdatesActivated) {
        [cell removeAllBindings];
        return;
    }
    // The table view can show this cell again for the same row without asking for a new one (for example when a list is
    // scrolled beyond its end). Without its bindings, it would then no longer follow the data.
    NSHashTable *endedCells = objc_getAssociatedObject(self, &endedCellsKey);
    if (endedCells == nil) {
        endedCells = [NSHashTable weakObjectsHashTable];
        objc_setAssociatedObject(self, &endedCellsKey, endedCells, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [endedCells addObject:cell];
    cell.jd_UIUpdates_bindingsEndWithReuse = TRUE;
}

@end
