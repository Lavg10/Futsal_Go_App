import 'dart:io';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

import '../services/auth_service.dart';

import 'package:shared_preferences/shared_preferences.dart';

class OwnerController extends ChangeNotifier {
  String? ownerName;
  double? averageRating;
  // Edit ground details and reload data
  Future<void> editGround(int index, Map<String, dynamic> data) async {
    if (index < 0 || index >= grounds.length) return;
    final ground = grounds[index];
    final groundId = ground['id']?.toString();
    if (groundId == null) return;

    // Optionally, handle images if you want to support editing images
    // For now, just update name/type/price
    bool success = await ApiService.updateGround(groundId, data);
    if (success) {
      await loadOwnerData();
    } else {
      print('Failed to update ground.');
    }
  }

  String futsalName = '';
  String? futsalId;
  bool loading = true;

  List<dynamic> grounds = [];
  Map<String, List<dynamic>> bookingsByStatus = {
    'pending': [],
    'accepted': [],
    'rejected': [],
  };

  // Init load futsal info + grounds + bookings
  Future<void> loadOwnerData() async {
    loading = true;
    notifyListeners();

    try {
      // Load owner name from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      ownerName = prefs.getString('name') ?? '';

      // Fetch grounds to get futsalId and futsalName
      grounds = await ApiService.fetchGrounds();
      if (grounds.isNotEmpty) {
        futsalName =
            grounds[0]['futsalName'] ??
            grounds[0]['ground_name'] ??
            'Your Futsal';
        futsalId =
            grounds[0]['futsalId']?.toString() ??
            grounds[0]['futsal_id']?.toString() ??
            grounds[0]['futsalId']?.toString();
        // Fetch average rating for this futsal (owner's user id)
        if (futsalId != null) {
          averageRating = await ApiService.getFutsalAverageRating(futsalId);
        } else {
          averageRating = null;
        }
      }

      // Fetch all bookings for this futsal and group by status
      if (futsalId != null) {
        final allBookings = await ApiService().fetchOwnerBookings(futsalId!);
        bookingsByStatus = {
          'pending': allBookings
              .where((b) => b['status'] == 'pending')
              .toList(),
          'accepted': allBookings
              .where((b) => b['status'] == 'accepted')
              .toList(),
          'rejected': allBookings
              .where((b) => b['status'] == 'rejected')
              .toList(),
        };
      } else {
        bookingsByStatus = {'pending': [], 'accepted': [], 'rejected': []};
      }
    } catch (e) {
      print('Error loading owner data: $e');
    }

    loading = false;
    notifyListeners();
  }

  Future<void> addGround(
    Map<String, dynamic> groundData,
    List<File> images,
  ) async {
    // Upload images first
    List<String> uploadedUrls = [];
    for (var img in images) {
      final url = await ApiService.uploadImage(img);
      if (url != null) uploadedUrls.add(url);
    }
    groundData['images'] = uploadedUrls;

    bool success = await ApiService.addGround(groundData);
    if (success) {
      await loadOwnerData();
    } else {
      print('Failed to add ground. Check backend response.');
    }
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    bool success = await ApiService().updateOwnerBookingStatus(
      bookingId,
      status,
    );
    if (success) {
      await loadOwnerData();
    }
  }

  void resetOwnerData() {
    futsalName = '';
    ownerName = null;
    futsalId = null;
    grounds = [];
    bookingsByStatus = {'pending': [], 'accepted': [], 'rejected': []};
    notifyListeners();
  }

  Future<void> logout() async {
    await ApiService.logout();
    resetOwnerData();
  }

  // Future<void> logout() async {
  //   await ApiService.logout();
  // }
}
