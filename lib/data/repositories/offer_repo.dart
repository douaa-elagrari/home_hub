import 'package:homehub/data/databases/dbhelper.dart';
import 'package:homehub/data/models/offer.dart';

class OfferRepository {
  final DBHelper _dbHelper = DBHelper();

  Future<int> insertOffer(Offer offer) async {
    return await DBHelper.insertOffer(offer.toMap());
  }

  Future<List<Offer>> getOffers() async {
    final maps = await DBHelper.getOffers();
    return maps.map((map) => Offer.fromMap(map)).toList();
  }

  Future<int> deleteExpiredOffers() async {
    return await DBHelper.deleteExpiredOffers();
  }
}
