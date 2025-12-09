import 'dart:io' show File;
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../models/product_model.dart';
import '../models/order_model.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  ///🔹 Firestore instance
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // 🔹 Stream of products
  Stream<List<ProductModel>> productsStream() {
    return _db
        .collection('products')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ProductModel.fromMap(d.data(), d.id))
            .toList());
  }

  // 🔹 Add a new order
  Future<void> addOrder(Map<String, dynamic> orderData) async {
    await _db.collection('orders').add(orderData);
  }

  // 🔹 Update order status
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    await _db.collection('orders').doc(orderId).update({'status': newStatus});
  }

  // 🔹 Delete an order
  Future<void> deleteOrder(String orderId) async {
    await _db.collection('orders').doc(orderId).delete();
  }

  // 🔹 Fetch all orders (optional, for admin)
  Future<List<OrderModel>> getOrders() async {
    final snapshot = await _db
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // 🔹 Upload Image to Firebase Storage (handles both mobile and web)
  Future<String?> uploadImage(dynamic imageInput) async {
    try {
      String fileName = DateTime.now().millisecondsSinceEpoch.toString();
      String extension = 'jpg';

      if (kIsWeb) {
        // 🔹 For web: imageInput should be Uint8List
        if (imageInput is! Uint8List) {
          print("⚠️ Web image must be Uint8List");
          return null;
        }

        final ref = _storage.ref().child("product_images/$fileName.$extension");
        final uploadTask = await ref.putData(
          imageInput,
          SettableMetadata(contentType: 'image/jpeg'),
        );
        final downloadUrl = await uploadTask.ref.getDownloadURL();
        print("✅ Uploaded image URL: $downloadUrl");
        return downloadUrl;
      } else {
        // 🔹 For mobile: imageInput should be File
        if (imageInput is! File) {
          print("⚠️ Mobile image must be File");
          return null;
        }

        if (!await imageInput.exists()) {
          print("⚠️ Image file not found: ${imageInput.path}");
          return null;
        }

        extension = imageInput.path.split('.').last.toLowerCase();
        final ref = _storage.ref().child("product_images/$fileName.$extension");
        final uploadTask = await ref.putFile(imageInput);
        final downloadUrl = await uploadTask.ref.getDownloadURL();
        print("✅ Uploaded image URL: $downloadUrl");
        return downloadUrl;
      }
    } on FirebaseException catch (e) {
      print("❌ Firebase upload error: ${e.code} - ${e.message}");
      return null;
    } catch (e) {
      print("❌ Unknown error uploading image: $e");
      return null;
    }
  }
}
