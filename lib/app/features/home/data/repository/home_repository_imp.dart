import 'package:athkari/app/core/services/app_database_services.dart';
import 'package:athkari/app/features/home/data/datasources/release_remote_datasources_imp.dart';
import 'package:athkari/app/features/home/domain/entity/daily_wered_progress_entity.dart';
import 'package:athkari/app/features/home/domain/repository/home_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class HomeRepositoryImp implements HomeRepository {
  final AppDataBaseServices _appDataBaseServices;
  HomeRepositoryImp(
    this._appDataBaseServices,
    ReleaseRemoteDataSorcesImp gitHubApiService,
  );
  @override
  Future<DailyWeredProgressEntity> getDailyWeredProgress() async {
    final db = await _appDataBaseServices.db;
    if (db == null) {
      return DailyWeredProgressEntity(totalWered: 0, compeletedWered: 0);
    }

    final totalRes = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM Adhkars WHERE in_daily_wered = 1',
    );
    final completedRes = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM Adhkars WHERE in_daily_wered = 1 AND is_compeleted = 1',
    );

    final totalWered = (totalRes.first['cnt'] as int?) ?? 0;
    final compeletedWered = (completedRes.first['cnt'] as int?) ?? 0;

    return DailyWeredProgressEntity(
        totalWered: totalWered, compeletedWered: compeletedWered);
  }

  @override
  Future<bool> resetDatabase() async {
    try {
      bool result = await InternetConnection().hasInternetAccess;
      if (result) {
        try {
          await _appDataBaseServices.clearAllTablesFromInternet();
        } catch (e) {
          if (kDebugMode) {
            print('Remote reset failed, falling back to local JSON: ');
          }
          await _appDataBaseServices.clearAllTablesFromJson();
        }
      } else {
        await _appDataBaseServices.clearAllTablesFromJson();
      }
    } catch (e) {
      if (kDebugMode) {
        print(e);
      }
      return false;
    }

    return true;
  }
}
