import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homehub/data/models/offer.dart';
import 'package:homehub/data/repositories/offer_repo.dart';
import 'offer_state.dart';

class OfferCubit extends Cubit<OfferState> {
  final OfferRepository _repository;

  OfferCubit(this._repository) : super(OfferInitial());

  Future<void> loadOffers() async {
    emit(OfferLoading());
    try {
      final offers = await _repository.getOffers();
      emit(OfferLoaded(offers));
    } catch (e) {
      emit(OfferError(e.toString()));
    }
  }

  Future<void> addOffer(Offer offer) async {
    try {
      await _repository.insertOffer(offer);
      await loadOffers();
    } catch (e) {
      emit(OfferError(e.toString()));
    }
  }

  Future<void> removeExpiredOffers() async {
    try {
      await _repository.deleteExpiredOffers();
      await loadOffers();
    } catch (e) {
      emit(OfferError(e.toString()));
    }
  }
}
