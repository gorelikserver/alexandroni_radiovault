import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/zelem_campaign_model.dart';
import '../models/zelem_response_model.dart';
import '../models/zelem_device_confirmation_model.dart';

/// Remote datasource for ZELEM campaigns
class ZelemRemoteDataSource {
  final _supabase = Supabase.instance.client;

  /// Get all campaigns
  Future<List<ZelemCampaignModel>> getCampaigns() async {
    try {
      final response = await _supabase
          .from('zelem_campaigns')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => ZelemCampaignModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch campaigns: $e');
    }
  }

  /// Get campaign by ID
  Future<ZelemCampaignModel> getCampaignById(String id) async {
    try {
      final response = await _supabase
          .from('zelem_campaigns')
          .select()
          .eq('id', id)
          .single();

      return ZelemCampaignModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to fetch campaign: $e');
    }
  }

  /// Get campaigns for user's department
  Future<List<ZelemCampaignModel>> getUserCampaigns(String departmentId) async {
    try {
      final response = await _supabase
          .from('zelem_campaigns')
          .select()
          .contains('target_department_ids', [departmentId])
          .eq('status', 'active')
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => ZelemCampaignModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch user campaigns: $e');
    }
  }

  /// Create campaign
  Future<ZelemCampaignModel> createCampaign(ZelemCampaignModel campaign) async {
    try {
      final response = await _supabase
          .from('zelem_campaigns')
          .insert(campaign.toJson())
          .select()
          .single();

      return ZelemCampaignModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to create campaign: $e');
    }
  }

  /// Update campaign
  Future<ZelemCampaignModel> updateCampaign(ZelemCampaignModel campaign) async {
    try {
      final response = await _supabase
          .from('zelem_campaigns')
          .update(campaign.toJson())
          .eq('id', campaign.id)
          .select()
          .single();

      return ZelemCampaignModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update campaign: $e');
    }
  }

  /// Close campaign
  Future<void> closeCampaign(String campaignId) async {
    try {
      await _supabase.rpc('close_campaign', params: {
        'campaign_uuid': campaignId,
      });
    } catch (e) {
      throw Exception('Failed to close campaign: $e');
    }
  }

  /// Get campaign statistics
  Future<Map<String, dynamic>> getCampaignStatistics(String campaignId) async {
    try {
      final response = await _supabase.rpc('get_campaign_statistics', params: {
        'campaign_uuid': campaignId,
      });

      return response as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to fetch campaign statistics: $e');
    }
  }

  /// Get responses for a campaign
  Future<List<ZelemResponseModel>> getCampaignResponses(
      String campaignId) async {
    try {
      final response = await _supabase
          .from('zelem_responses')
          .select()
          .eq('campaign_id', campaignId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => ZelemResponseModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch campaign responses: $e');
    }
  }

  /// Get user's response for a campaign
  Future<ZelemResponseModel?> getUserResponse(
    String campaignId,
    String userId,
  ) async {
    try {
      final response = await _supabase
          .from('zelem_responses')
          .select()
          .eq('campaign_id', campaignId)
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) return null;
      return ZelemResponseModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to fetch user response: $e');
    }
  }

  /// Create or update response
  Future<ZelemResponseModel> saveResponse(ZelemResponseModel response) async {
    try {
      final result = await _supabase
          .from('zelem_responses')
          .upsert(response.toJson())
          .select()
          .single();

      return ZelemResponseModel.fromJson(result);
    } catch (e) {
      throw Exception('Failed to save response: $e');
    }
  }

  /// Get device confirmations for a response
  Future<List<ZelemDeviceConfirmationModel>> getResponseConfirmations(
    String responseId,
  ) async {
    try {
      final response = await _supabase
          .from('zelem_device_confirmations')
          .select()
          .eq('response_id', responseId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => ZelemDeviceConfirmationModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch confirmations: $e');
    }
  }

  /// Save device confirmation
  Future<ZelemDeviceConfirmationModel> saveConfirmation(
    ZelemDeviceConfirmationModel confirmation,
  ) async {
    try {
      final response = await _supabase
          .from('zelem_device_confirmations')
          .upsert(confirmation.toJson())
          .select()
          .single();

      return ZelemDeviceConfirmationModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to save confirmation: $e');
    }
  }

  /// Save multiple confirmations in batch
  Future<List<ZelemDeviceConfirmationModel>> saveConfirmations(
    List<ZelemDeviceConfirmationModel> confirmations,
  ) async {
    try {
      final response = await _supabase
          .from('zelem_device_confirmations')
          .upsert(confirmations.map((c) => c.toJson()).toList())
          .select();

      return (response as List)
          .map((json) => ZelemDeviceConfirmationModel.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to save confirmations: $e');
    }
  }
}
