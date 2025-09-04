import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_pemula/model/post.dart';
import 'package:http/http.dart' as http;

class Repository {
  final baseUrl = 'http://192.168.43.43:8080/api';

  Map<String, String> get headers => {
        'Accept': 'application/json',
      };

  Future<Map<String, dynamic>> fetchPosts(int page) async {
    final uri = Uri.parse('$baseUrl/posts?page=$page');
    print('GET: $uri');
    try {
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<Post> posts = (data['data']['data'] as List)
            .map((postJson) => Post.fromJson(postJson))
            .toList();
        return {
          'posts': posts,
          'nextPageUrl': data['data']['next_page_url'],
        };
      } else {
        final errorBody = response.body;
        print('Failed to load posts. Status: ${response.statusCode}, Body: $errorBody');
        throw Exception('Failed to load data: ${response.statusCode}\nError: $errorBody');
      }
    } catch (e) {
      print('Fetch posts error: $e');
      throw Exception('A network error occurred: $e');
    }
  }

  Future<bool> insertPost(Uint8List? imageBytes, String? imageName, String title, String content) async {
    final uri = Uri.parse('$baseUrl/posts');
    print('POST: $uri');
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(headers);
      request.fields['title'] = title;
      request.fields['content'] = content;

      if (imageBytes != null && imageName != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'image', 
          imageBytes, 
          filename: imageName
        ));
      }

      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      print('Insert Response Status: ${response.statusCode}');
      print('Insert Response Body: $responseData');

      return response.statusCode == 201;

    } catch (e) {
      print('Insert post error: $e');
      return false;
    }
  }

  Future<bool> updatePost(Uint8List? imageBytes, String? imageName, String title, String content, int id) async {
    final uri = Uri.parse('$baseUrl/posts/$id');
    print('POST (for PUT): $uri');
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(headers);
      request.fields['title'] = title;
      request.fields['content'] = content;
      request.fields['_method'] = 'PUT';

      if (imageBytes != null && imageName != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'image', 
          imageBytes, 
          filename: imageName
        ));
      }

      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      print('Update Response Status: ${response.statusCode}');
      print('Update Response Body: $responseData');

      return response.statusCode == 200;

    } catch (e) {
      print('Update post error: $e');
      return false;
    }
  }

  Future<bool> deletePost(int id) async {
    final uri = Uri.parse('$baseUrl/posts/$id');
    print('DELETE: $uri');
    try {
      final response = await http.delete(uri, headers: headers);

      print('Delete Response Status: ${response.statusCode}');
      print('Delete Response Body: ${response.body}');

      return response.statusCode == 200;

    } catch (e) {
      print('Delete post error: $e');
      return false;
    }
  }
}