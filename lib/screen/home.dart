import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_pemula/api/respository.dart';
import 'package:flutter_pemula/component/post_view.dart';
import 'package:flutter_pemula/model/post.dart';
import 'package:image_picker/image_picker.dart';

class Home extends StatefulWidget {
  final String title;

  const Home({
    super.key,
    required this.title,
  });

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final ScrollController _scrollController = ScrollController();
  final Repository _apiService = Repository();
  final ImagePicker _picker = ImagePicker();

  final List<Post> _posts = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      _loadMorePosts();
    }
  }

  Future<void> _loadPosts() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final result = await _apiService.fetchPosts(_currentPage);
      if (!mounted) return;
      setState(() {
        _posts.addAll(result['posts']);
        _hasMore = result['nextPageUrl'] != null;
        if (_hasMore) _currentPage++;
        _errorMessage = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Failed to load posts: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoading || !_hasMore) return;
    setState(() => _isLoading = true);

    try {
      final result = await _apiService.fetchPosts(_currentPage);
      if (!mounted) return;
      setState(() {
        _posts.addAll(result['posts']);
        _hasMore = result['nextPageUrl'] != null;
        if (_hasMore) _currentPage++;
      });
    } catch (e) {
      // Handle error silently for subsequent loads
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _refreshPosts() async {
    setState(() {
      _posts.clear();
      _currentPage = 1;
      _hasMore = true;
      _errorMessage = '';
    });
    await _loadPosts();
  }

  void _showSnackbar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : Colors.green,
      ),
    );
  }

  Future<void> _deletePost(Post post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Delete')),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    try {
      final success = await _apiService.deletePost(post.id);
      if (!mounted) return;

      if (success) {
        _showSnackbar('Post deleted successfully');
        setState(() => _posts.removeWhere((p) => p.id == post.id));
      } else {
        _showSnackbar('Failed to delete post', isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackbar('An error occurred: $e', isError: true);
    }
  }

  Future<void> _showPostFormDialog({Post? post}) async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: post?.title);
    final contentController = TextEditingController(text: post?.content);
    XFile? pickedImage;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool isSaving = false;
        String? imageError;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(post == null ? 'Add Post' : 'Edit Post'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
                        validator: (v) => v!.trim().isEmpty ? 'Title is required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: contentController,
                        decoration: const InputDecoration(labelText: 'Content', border: OutlineInputBorder()),
                        maxLines: 4,
                        validator: (v) => v!.trim().isEmpty ? 'Content is required' : null,
                      ),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ElevatedButton.icon(
                                onPressed: () async {
                                  final xFile = await _picker.pickImage(source: ImageSource.gallery);
                                  if (xFile != null) {
                                    setDialogState(() {
                                      pickedImage = xFile;
                                      imageError = null; // Clear error when image is picked
                                    });
                                  }
                                },
                                icon: const Icon(Icons.image),
                                label: const Text('Image'),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  pickedImage?.name ?? 'No image selected',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (imageError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                imageError!,
                                style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12),
                              ),
                            )
                        ],
                      ),
                      if (isSaving) const Padding(padding: EdgeInsets.only(top: 16), child: CircularProgressIndicator()),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: isSaving ? null : () async {
                    if (!formKey.currentState!.validate()) return;

                    // Validate image for new posts
                    if (post == null && pickedImage == null) {
                      setDialogState(() => imageError = 'Image is required for new post');
                      return;
                    }

                    setDialogState(() => isSaving = true);

                    try {
                      Uint8List? imageBytes;
                      String? imageName;
                      if (pickedImage != null) {
                        imageBytes = await pickedImage!.readAsBytes();
                        imageName = pickedImage!.name;
                      }

                      final success = post == null
                          ? await _apiService.insertPost(imageBytes, imageName, titleController.text, contentController.text)
                          : await _apiService.updatePost(imageBytes, imageName, titleController.text, contentController.text, post.id);
                      
                      if (!mounted) return;

                      if (success) {
                        // ignore: use_build_context_synchronously
                        Navigator.of(dialogContext).pop();
                        _showSnackbar('Post ${post == null ? 'created' : 'updated'} successfully');
                        _refreshPosts();
                      } else {
                        _showSnackbar('Operation failed. Please try again.', isError: true);
                        setDialogState(() => isSaving = false);
                      }
                    } catch (e) {
                      if (!mounted) return;
                      _showSnackbar('An error occurred: $e', isError: true);
                      setDialogState(() => isSaving = false);
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _refreshPosts)],
      ),
      body: _buildContent(),
      floatingActionButton: FloatingActionButton(onPressed: _showPostFormDialog, child: const Icon(Icons.add)),
    );
  }

  Widget _buildContent() {
    if (_errorMessage.isNotEmpty) {
      return Center(child: Text(_errorMessage));
    }
    if (_posts.isEmpty && _isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_posts.isEmpty) {
      return const Center(child: Text('No posts yet.'));
    }
    return RefreshIndicator(
      onRefresh: _refreshPosts,
      child: ListView.builder(
        controller: _scrollController,
        itemCount: _posts.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _posts.length) {
            return _buildLoader();
          }
          final post = _posts[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PostView(post: post),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => _showPostFormDialog(post: post)),
                      IconButton(icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error), onPressed: () => _deletePost(post)),
                    ],
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoader() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Center(
        child: _hasMore ? const CircularProgressIndicator() : const Text('No more posts'),
      ),
    );
  }
}