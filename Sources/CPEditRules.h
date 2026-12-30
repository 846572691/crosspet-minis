#pragma once
#include <stdbool.h>
static inline bool CPAllowEdit(bool sensitive, bool foreground, bool focused,
                               bool marked, bool visible, bool editable) {
    return !sensitive && foreground && focused && !marked && visible && editable;
}
static inline bool CPValidReview(bool enabled, bool manual, unsigned long gen,
                                 unsigned long current, bool sameEditor) {
    return enabled && !manual && gen == current && sameEditor;
}
