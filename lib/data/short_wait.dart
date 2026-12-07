/// Buckets the place screen offers that count as a short wait.
const shortWaitLabels = {'0-5 دقائق', '5-15 دقيقة'};

bool isShortWait(String? label) => label != null && shortWaitLabels.contains(label);

/// True when [next] is a short bucket and [previous] was already observed and was not.
/// A missing [previous] is the first time we have seen the place, so it is not a change.
bool shortWaitBecameShort(String? previous, String? next) {
  if (previous == null) return false;
  return isShortWait(next) && !isShortWait(previous);
}
