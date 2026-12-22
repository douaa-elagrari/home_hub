import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/review.dart';
import '../../../data/repositories/review_repository.dart';
import '../../auth/session_x.dart';
import '../cubit/reviews_cubit.dart';

const _minComment = 5;
const _maxComment = 500;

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
          final mine = state.mine(me.id);
          final canReview = me.id != providerId;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionHeader(title: 'reviews'),
            _SummaryCard(
              state: state,
              action: canReview ? (mine == null ? 'writeReview' : 'editReview') : null,
              onAction: () => _openForm(context, mine),
            ),
            const SizedBox(height: 14),
            if (state.loading)
              const LoadingView()
            else if (state.reviews.isEmpty)
              _EmptyReviews(onWrite: canReview ? () => _openForm(context, null) : null)
            else
              ...state.reviews.map((r) => _ReviewTile(
                    review: r,
                    isMine: r.ownerId == me.id,
                    onEdit: () => _openForm(context, r),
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
    final cubit = context.read<ReviewsCubit>()..clearFormError();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => BlocProvider.value(value: cubit, child: _ReviewForm(existing: existing)),
    );
  }
}

/// Average, stars, count, a bar per star level and the write button.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.state, this.action, required this.onAction});
  final ReviewsState state;
  final String? action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final counts = List<int>.filled(6, 0);
    for (final r in state.reviews) {
      counts[r.rating.round().clamp(1, 5)]++;
    }
    final total = state.reviews.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Column(children: [
              Text(state.summary.count == 0 ? '–' : state.summary.average.toStringAsFixed(1),
                  style: theme.textTheme.headlineMedium?.copyWith(fontSize: 40, height: 1)),
              const SizedBox(height: 6),
              RatingStars(rating: state.summary.average, size: 16),
              const SizedBox(height: 4),
              Text(context.tr('reviewCount', {'n': state.summary.count}), style: theme.textTheme.bodySmall),
            ]),
            const SizedBox(width: 20),
            Expanded(
              child: Column(children: [
                for (var star = 5; star >= 1; star--)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(children: [
                      SizedBox(width: 12, child: Text('$star', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700))),
                      const Icon(Icons.star_rounded, size: 13, color: AppColors.warning),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: total == 0 ? 0 : counts[star] / total,
                            minHeight: 7,
                            color: AppColors.warning,
                            backgroundColor: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.12),
                          ),
                        ),
                      ),
                    ]),
                  ),
              ]),
            ),
          ]),
          if (action != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onAction,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                icon: Icon(action == 'writeReview' ? Icons.rate_review_outlined : Icons.edit_outlined, size: 19),
                label: Text(context.tr(action!)),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _EmptyReviews extends StatelessWidget {
  const _EmptyReviews({this.onWrite});
  final VoidCallback? onWrite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.10)),
      ),
      child: Column(children: [
        Icon(Icons.forum_outlined, size: 40, color: theme.colorScheme.primary.withValues(alpha: 0.5)),
        const SizedBox(height: 10),
        Text(context.tr('noReviewsYet'), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
      ]),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.isMine, required this.onEdit, required this.onDelete});
  final Review review;
  final bool isMine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = review.reviewerName.isEmpty ? context.tr('anonymous') : review.reviewerName;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        shape: isMine
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.35)))
            : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              AppAvatar(name: name, radius: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium)),
                    if (isMine) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: theme.colorScheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                        child: Text(context.tr('you'), style: TextStyle(color: theme.colorScheme.primary, fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 2),
                  Row(children: [
                    RatingStars(rating: review.rating, size: 14),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(Formatters.date(review.createdAt, locale: context.langCode),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                    ),
                  ]),
                ]),
              ),
              if (isMine)
                PopupMenuButton<int>(
                  icon: Icon(Icons.more_vert, color: theme.colorScheme.onSurfaceVariant),
                  onSelected: (v) => v == 0 ? onEdit() : onDelete(),
                  itemBuilder: (ctx) => [
                    PopupMenuItem(value: 0, child: Row(children: [const Icon(Icons.edit_outlined, size: 18), const SizedBox(width: 10), Text(ctx.tr('editReview'))])),
                    PopupMenuItem(
                      value: 1,
                      child: Row(children: [
                        const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                        const SizedBox(width: 10),
                        Text(ctx.tr('delete'), style: const TextStyle(color: AppColors.danger)),
                      ]),
                    ),
                  ],
                )
              else
                const SizedBox(width: 8),
            ]),
            if (review.comment.isNotEmpty) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Text(review.comment, style: theme.textTheme.bodyLarge?.copyWith(height: 1.4)),
              ),
            ],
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

  static const _ratingLabels = ['', 'rating1', 'rating2', 'rating3', 'rating4', 'rating5'];

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await context.read<ReviewsCubit>().submit(_rating, _comment.text);
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<ReviewsCubit>().state;
    final error = state.formError;
    final ratingError = error == 'errorRating';
    final commentError = error == 'errorCommentShort';
    final otherError = error != null && !ratingError && !commentError;
    final length = _comment.text.trim().length;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(context.tr(widget.existing == null ? 'writeReview' : 'editReview'), style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(context.tr('reviewPrompt'), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 18),

          // Stars with a word for the chosen level.
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: (ratingError ? AppColors.danger : AppColors.warning).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ratingError ? AppColors.danger.withValues(alpha: 0.6) : Colors.transparent),
            ),
            child: Column(children: [
              RatingStars(
                rating: _rating,
                size: 40,
                onChanged: (v) {
                  setState(() => _rating = v);
                  context.read<ReviewsCubit>().clearFormError();
                },
              ),
              const SizedBox(height: 6),
              Text(
                _rating == 0 ? context.tr('tapToRate') : context.tr(_ratingLabels[_rating.round()]),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: ratingError ? AppColors.danger : (_rating == 0 ? theme.colorScheme.onSurfaceVariant : AppColors.warning),
                ),
              ),
            ]),
          ),
          if (ratingError) _InlineError(text: context.tr('errorRating')),
          const SizedBox(height: 16),

          TextField(
            controller: _comment,
            maxLines: 5,
            minLines: 3,
            maxLength: _maxComment,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              setState(() {});
              if (commentError && _comment.text.trim().length >= _minComment) {
                context.read<ReviewsCubit>().clearFormError();
              }
            },
            decoration: InputDecoration(
              labelText: context.tr('yourComment'),
              alignLabelWithHint: true,
              hintText: context.tr('reviewHint'),
              counterText: '',
              errorText: commentError ? context.tr('errorCommentShort') : null,
              errorMaxLines: 2,
            ),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Icon(
              length >= _minComment ? Icons.check_circle_rounded : Icons.info_outline_rounded,
              size: 15,
              color: length >= _minComment ? AppColors.success : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(context.tr('reviewMinChars', {'n': _minComment}),
                  style: theme.textTheme.bodySmall?.copyWith(color: length >= _minComment ? AppColors.success : null)),
            ),
            Text('${_comment.text.length}/$_maxComment', style: theme.textTheme.bodySmall),
          ]),
          if (otherError) ...[const SizedBox(height: 12), _InlineError(text: context.tr(error), boxed: true)],
          const SizedBox(height: 20),
          PrimaryButton(label: 'submit', loading: state.submitting, onPressed: _submit),
        ]),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.text, this.boxed = false});
  final String text;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final row = Row(children: [
      const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.danger),
      const SizedBox(width: 6),
      Expanded(child: Text(text, style: const TextStyle(color: AppColors.danger, fontSize: 13, fontWeight: FontWeight.w600))),
    ]);
    if (!boxed) return Padding(padding: const EdgeInsets.only(top: 8, left: 4), child: row);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
      child: row,
    );
  }
}
