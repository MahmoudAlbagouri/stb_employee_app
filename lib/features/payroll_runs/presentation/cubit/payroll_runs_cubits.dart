import 'package:stb_core/state/resource_cubit.dart';

import '../../domain/payroll_review.dart';
import '../../domain/payroll_run.dart';

class PayrollRunsCubit extends ResourceCubit<List<PayrollRun>> {
  PayrollRunsCubit(PayrollRunsRepository repository) : super(repository.runs);
}

class PayrollRunCubit extends ResourceCubit<PayrollRunDetail> {
  PayrollRunCubit(PayrollRunsRepository repository, String id)
    : super(() => repository.run(id));
}

class PayrollReviewCubit extends ResourceCubit<PayrollReview> {
  PayrollReviewCubit(PayrollRunsRepository repository, String id)
    : super(() => repository.review(id));
}
