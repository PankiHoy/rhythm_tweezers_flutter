import '../../../../../core/branding/app_brand.dart';
import '../../../domain/performance_review.dart';

extension JudgeRemarkText on JudgeLines {
  /// The judge's sentence for [remark]. Exhaustive, so a new remark cannot
  /// ship without copy.
  String lineFor(ReviewRemark remark) => switch (remark) {
    ReviewRemark.flawless => flawless,
    ReviewRemark.shortHairsSteady => shortHairsSteady,
    ReviewRemark.shortHairsShaky => shortHairsShaky,
    ReviewRemark.curlyHairsStrong => curlyHairsStrong,
    ReviewRemark.curlyHairsWeak => curlyHairsWeak,
    ReviewRemark.memoryStrong => memoryStrong,
    ReviewRemark.memoryWeak => memoryWeak,
    ReviewRemark.finaleStrong => finaleStrong,
    ReviewRemark.finaleWeak => finaleWeak,
    ReviewRemark.overallSolid => overallSolid,
    ReviewRemark.overallRough => overallRough,
  };
}
