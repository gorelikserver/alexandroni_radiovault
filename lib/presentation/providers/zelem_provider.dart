import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/zelem_remote_datasource.dart';
import '../../domain/entities/zelem_campaign.dart';
import '../../domain/entities/zelem_response.dart';
import '../../domain/entities/zelem_device_confirmation.dart';
import '../../data/models/zelem_campaign_model.dart';
import '../../data/models/zelem_response_model.dart';
import '../../data/models/zelem_device_confirmation_model.dart';

/// ZELEM datasource provider
final zelemDataSourceProvider = Provider<ZelemRemoteDataSource>((ref) {
  return ZelemRemoteDataSource();
});

/// All campaigns provider
final campaignsProvider =
    FutureProvider.autoDispose<List<ZelemCampaign>>((ref) async {
  final dataSource = ref.watch(zelemDataSourceProvider);
  return await dataSource.getCampaigns();
});

/// User campaigns provider (for specific department)
final userCampaignsProvider =
    FutureProvider.autoDispose.family<List<ZelemCampaign>, String>(
  (ref, departmentId) async {
    final dataSource = ref.watch(zelemDataSourceProvider);
    return await dataSource.getUserCampaigns(departmentId);
  },
);

/// Campaign by ID provider
final campaignByIdProvider =
    FutureProvider.autoDispose.family<ZelemCampaign, String>(
  (ref, id) async {
    final dataSource = ref.watch(zelemDataSourceProvider);
    return await dataSource.getCampaignById(id);
  },
);

/// Campaign statistics provider
final campaignStatsProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
  (ref, campaignId) async {
    final dataSource = ref.watch(zelemDataSourceProvider);
    return await dataSource.getCampaignStatistics(campaignId);
  },
);

/// Campaign responses provider
final campaignResponsesProvider =
    FutureProvider.autoDispose.family<List<ZelemResponse>, String>(
  (ref, campaignId) async {
    final dataSource = ref.watch(zelemDataSourceProvider);
    return await dataSource.getCampaignResponses(campaignId);
  },
);

/// User response provider
final userResponseProvider = FutureProvider.autoDispose
    .family<ZelemResponse?, ({String campaignId, String userId})>(
  (ref, params) async {
    final dataSource = ref.watch(zelemDataSourceProvider);
    return await dataSource.getUserResponse(params.campaignId, params.userId);
  },
);

/// Response confirmations provider
final responseConfirmationsProvider =
    FutureProvider.autoDispose.family<List<ZelemDeviceConfirmation>, String>(
  (ref, responseId) async {
    final dataSource = ref.watch(zelemDataSourceProvider);
    return await dataSource.getResponseConfirmations(responseId);
  },
);

/// ZELEM controller for mutations
class ZelemController extends StateNotifier<AsyncValue<void>> {
  final ZelemRemoteDataSource _dataSource;
  final Ref _ref;

  ZelemController(this._dataSource, this._ref)
      : super(const AsyncValue.data(null));

  /// Create campaign
  Future<bool> createCampaign(ZelemCampaign campaign) async {
    state = const AsyncValue.loading();
    try {
      final model = ZelemCampaignModel.fromEntity(campaign);
      await _dataSource.createCampaign(model);
      state = const AsyncValue.data(null);
      _ref.invalidate(campaignsProvider);
      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }

  /// Close campaign
  Future<bool> closeCampaign(String campaignId) async {
    state = const AsyncValue.loading();
    try {
      await _dataSource.closeCampaign(campaignId);
      state = const AsyncValue.data(null);
      _ref.invalidate(campaignsProvider);
      _ref.invalidate(campaignByIdProvider(campaignId));
      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }

  /// Submit response with confirmations
  Future<bool> submitResponse({
    required ZelemResponse response,
    required List<ZelemDeviceConfirmation> confirmations,
  }) async {
    state = const AsyncValue.loading();
    try {
      // Save response
      final responseModel = ZelemResponseModel.fromEntity(response);
      final savedResponse = await _dataSource.saveResponse(responseModel);

      // Save confirmations
      final confirmationModels = confirmations
          .map((c) => ZelemDeviceConfirmationModel.fromEntity(c))
          .toList();
      await _dataSource.saveConfirmations(confirmationModels);

      state = const AsyncValue.data(null);
      _ref.invalidate(campaignResponsesProvider(response.campaignId));
      _ref.invalidate(userResponseProvider((
        campaignId: response.campaignId,
        userId: response.userId,
      )));
      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      return false;
    }
  }
}

/// ZELEM controller provider
final zelemControllerProvider =
    StateNotifierProvider<ZelemController, AsyncValue<void>>((ref) {
  return ZelemController(ref.read(zelemDataSourceProvider), ref);
});
