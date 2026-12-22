import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/review.dart';
import '../../../data/repositories/review_repository.dart';
import '../../auth/session_x.dart';
import '../cubit/reviews_cubit.dart';

/// Ratings summary, list, and (when allowed) the user's own review form.
class ReviewsSection extends StatelessWidget {
  const ReviewsSection({super.key, required this.providerId});
  final String providerId;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return BlocProvider(
      create: (_) => ReviewsCubit(sl<ReviewRepository>(), providerId: providerId, userId: me.id),
      child: BlocConsumer<ReviewsCubit, ReviewsState>(
        listenWhen: (a, b) => b.message != null && a.message != b.message,
        listener: (context, s) => showSnack(context, s.message!, error: s.isError),
        builder: (context, state) {
          final theme = Theme.of(context);
          final mine = state.mine(me.id);
          final canReview = me.id != providerId;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionHeader(
              title: 'reviews',
              action: canReview ? (mine == null ? 'writeReview' : 'editReview') : null,
              onAction: () => _openForm(context, mine),
            ),
            Row(children: [
              Text(state.summary.count == 0 ? '–' : state.summary.average.toStringAsFixed(1),
                  style: theme.textTheme.headlineMedium),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                RatingStars(rating: state.summary.average, size: 20),
                Text(context.tr('reviewCount', {'n': state.summary.count}), style: theme.textTheme.bodySmall),
              ]),
            ]),
            const SizedBox(height: 12),
            if (state.loading)
              const LoadingView()
            else if (state.reviews.isEmpty)
              EmptyView(message: 'noReviewsYet', icon: Icons.rate_review_outlined)
            else
              ...state.reviews.map((r) => _ReviewTile(
                    review: r,
                    isMine: r.ownerId == me.id,
                    onDelete: () async {
                      if (await confirmDialog(context, title: 'deleteReviewQ', danger: true, confirm: 'delete')) {
                        if (context.mounted) context.read<ReviewsCubit>().delete(r.id);
                      }
                    },
                  )),
          ]);
        },
      ),
    );
  }

  void _openForm(BuildContext context, Review? existing) {
    final cubit = context.read<ReviewsCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(value: cubit, child: _ReviewForm(existing: existing)),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.isMine, required this.onDelete});
  final Review review;
  final bool isMine;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = review.reviewerName.isEmpty ? context.tr('anonymous') : review.reviewerName;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppAvatar(name: name, radius: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(isMine ? '$name (${context.tr('you')})' : name, style: theme.textTheme.titleMedium)),
                  RatingStars(rating: review.rating, size: 14),
                ]),
                Text(Formatters.date(review.createdAt, locale: context.langCode), style: theme.textTheme.bodySmall),
                const SizedBox(height: 6),
                Text(review.comment, style: theme.textTheme.bodyLarge),
              ]),
            ),
            if (isMine)
              IconButton(tooltip: context.tr('delete'), icon: const Icon(Icons.delete_outline), onPressed: onDelete),
          ]),
        ),
      ),
    );
  }
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({this.existing});
  final Review? existing;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  late double _rating = widget.existing?.rating ?? 0;
  late final _comment = TextEditingController(text: widget.existing?.comment ?? '');

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final submitting = context.select<ReviewsCubit, bool>((c) => c.state.submitting);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(context.tr(widget.existing == null ? 'writeReview' : 'editReview'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        RatingStars(rating: _rating, size: 38, onChanged: (v) => setState(() => _rating = v)),
        const SizedBox(height: 16),
        AppTextField(controller: _comment, label: 'yourComment', maxLines: 4, maxLength: 500),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'submit',
          loading: submitting,
          onPressed: () async {
            final ok = await context.read<ReviewsCubit>().submit(_rating, _comment.text);
            if (ok && context.mounted) Navigator.pop(context);
          },
        ),
      ]),
    );
  }
}
