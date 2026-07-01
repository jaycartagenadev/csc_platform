import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/extensions.dart';
import '../bloc/files_bloc.dart';
import '../bloc/files_event.dart';
import '../bloc/files_state.dart';
import '../widgets/folder_card.dart';
import '../widgets/document_tile.dart';
import '../widgets/files_search_bar.dart';
import '../widgets/breadcrumb_nav.dart';

/// Main page for browsing files and documents
class FilesPage extends StatefulWidget {
  const FilesPage({super.key});

  @override
  State<FilesPage> createState() => _FilesPageState();
}

class _FilesPageState extends State<FilesPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Trigger initial fetch after the widget is mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FilesBloc>().add(const LoadRootFolders());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openDownloadedFile(BuildContext context, String downloadUrl) {
    // Note: Opening files requires url_launcher or open_file package
    // For now, copy the URL to clipboard and show a message
    Clipboard.setData(ClipboardData(text: downloadUrl));
    context.showSnackBar('File URL copied to clipboard');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Files & Documents'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<FilesBloc>().add(const RefreshCurrentFolder());
            },
          ),
        ],
      ),
      body: BlocConsumer<FilesBloc, FilesState>(
        listener: (context, state) {
          if (state is DownloadComplete) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Downloaded: ${state.documentName}'),
                action: SnackBarAction(
                  label: 'Open',
                  onPressed: () => _openDownloadedFile(context, state.downloadUrl),
                ),
              ),
            );
          } else if (state is DownloadFailed) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Download failed: ${state.error}'),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          return Column(
            children: [
              // Search bar
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: FilesSearchBar(
                  controller: _searchController,
                  onSearch: (query) {
                    context.read<FilesBloc>().add(SearchDocuments(query));
                  },
                  onClear: () {
                    _searchController.clear();
                    context.read<FilesBloc>().add(const ClearSearch());
                  },
                ),
              ),

              // Breadcrumb navigation
              if (state is FolderContentsLoaded)
                BreadcrumbNav(
                  breadcrumbs: state.breadcrumbs,
                  onBreadcrumbTap: (index) {
                    _navigateToBreadcrumb(context, state.breadcrumbs, index);
                  },
                ),
              if (state is SearchResultsLoaded && state.previousBreadcrumbs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.search, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Search results for "${state.query}"',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          _searchController.clear();
                          context.read<FilesBloc>().add(const ClearSearch());
                        },
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                ),

              // Content
              Expanded(
                child: _buildContent(context, state),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, FilesState state) {
    if (state is FilesLoading || state is SearchingDocuments) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is FilesError) {
      return _buildErrorState(context, state);
    }

    if (state is RootFoldersLoaded) {
      return _buildRootFolders(context, state);
    }

    if (state is FolderContentsLoaded) {
      return _buildFolderContents(context, state);
    }

    if (state is SearchResultsLoaded) {
      return _buildSearchResults(context, state);
    }

    if (state is DownloadingDocument) {
      return _buildContent(context, state.previousState);
    }

    if (state is DownloadComplete || state is DownloadFailed) {
      final previousState = state is DownloadComplete
          ? state.previousState
          : (state as DownloadFailed).previousState;
      return _buildContent(context, previousState);
    }

    return const Center(child: Text('Select a folder to browse'));
  }

  Widget _buildErrorState(BuildContext context, FilesError state) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: AppColors.error),
          const SizedBox(height: 16),
          Text(
            state.message,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              context.read<FilesBloc>().add(const LoadRootFolders());
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildRootFolders(BuildContext context, RootFoldersLoaded state) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<FilesBloc>().add(const LoadRootFolders());
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        children: [
          // Recent documents section
          if (state.recentDocuments.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                'Recent Documents',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
            ),
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: state.recentDocuments.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final doc = state.recentDocuments[index];
                  return _buildRecentDocumentCard(context, doc);
                },
              ),
            ),
            const SizedBox(height: 16),
            const Divider(),
          ],

          // Folders section
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'Folders',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ),
          if (state.folders.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32.0),
              child: Center(
                child: Text('No folders available'),
              ),
            )
          else
            ...state.folders.map(
              (folder) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: FolderCard(
                  folder: folder,
                  onTap: () {
                    context.read<FilesBloc>().add(OpenFolder(
                          folderId: folder.id,
                          folderName: folder.name,
                        ));
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentDocumentCard(BuildContext context, dynamic doc) {
    return Card(
      child: InkWell(
        onTap: () {
          context.read<FilesBloc>().add(DownloadDocument(
                documentId: doc.id,
                documentName: doc.name,
              ));
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 120,
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _getDocumentIcon(doc.mimeType),
                size: 32,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 8),
              Text(
                doc.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFolderContents(BuildContext context, FolderContentsLoaded state) {
    final isEmpty = state.subfolders.isEmpty && state.documents.isEmpty;

    return RefreshIndicator(
      onRefresh: () async {
        context.read<FilesBloc>().add(const RefreshCurrentFolder());
      },
      child: isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.folder_open, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('This folder is empty'),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              children: [
                // Subfolders
                if (state.subfolders.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      'Folders',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ),
                  ...state.subfolders.map(
                    (folder) => Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: FolderCard(
                        folder: folder,
                        onTap: () {
                          context.read<FilesBloc>().add(OpenFolder(
                                folderId: folder.id,
                                folderName: folder.name,
                              ));
                        },
                      ),
                    ),
                  ),
                ],

                // Documents
                if (state.documents.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      'Documents',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ),
                  ...state.documents.map(
                    (doc) => DocumentTile(
                      document: doc,
                      onTap: () => _onDocumentTap(context, doc),
                      onDownload: () {
                        context.read<FilesBloc>().add(DownloadDocument(
                              documentId: doc.id,
                              documentName: doc.name,
                            ));
                      },
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildSearchResults(BuildContext context, SearchResultsLoaded state) {
    if (state.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text('No documents found for "${state.query}"'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      itemCount: state.documents.length,
      itemBuilder: (context, index) {
        final doc = state.documents[index];
        return DocumentTile(
          document: doc,
          onTap: () => _onDocumentTap(context, doc),
          onDownload: () {
            context.read<FilesBloc>().add(DownloadDocument(
                  documentId: doc.id,
                  documentName: doc.name,
                ));
          },
        );
      },
    );
  }

  void _onDocumentTap(BuildContext context, dynamic doc) {
    // Navigate to document detail or preview
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<FilesBloc>(),
          child: DocumentDetailPage(document: doc),
        ),
      ),
    );
  }

  void _navigateToBreadcrumb(
    BuildContext context,
    List<BreadcrumbItem> breadcrumbs,
    int index,
  ) {
    if (index == 0) {
      context.read<FilesBloc>().add(const NavigateToRoot());
    } else if (index < breadcrumbs.length - 1) {
      // Navigate back to that folder
      final targetBreadcrumb = breadcrumbs[index];
      // Remove all breadcrumbs after the target
      while (breadcrumbs.length > index) {
        context.read<FilesBloc>().add(const NavigateBack());
      }
      context.read<FilesBloc>().add(OpenFolder(
            folderId: targetBreadcrumb.id,
            folderName: targetBreadcrumb.name,
          ));
    }
  }

  IconData _getDocumentIcon(String mimeType) {
    if (mimeType.startsWith('image/')) return Icons.image;
    if (mimeType == 'application/pdf') return Icons.picture_as_pdf;
    if (mimeType.contains('spreadsheet') || mimeType.contains('excel')) {
      return Icons.table_chart;
    }
    if (mimeType.contains('presentation') || mimeType.contains('powerpoint')) {
      return Icons.slideshow;
    }
    if (mimeType.contains('document') || mimeType.contains('word')) {
      return Icons.description;
    }
    return Icons.insert_drive_file;
  }
}

/// Document detail page (placeholder)
class DocumentDetailPage extends StatelessWidget {
  final dynamic document;

  const DocumentDetailPage({super.key, required this.document});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(document.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () {
              context.read<FilesBloc>().add(DownloadDocument(
                    documentId: document.id,
                    documentName: document.name,
                  ));
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Document info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _getDocumentIcon(document.mimeType),
                          size: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                document.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                document.formattedSize,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (document.description != null) ...[
                      const SizedBox(height: 16),
                      Text(document.description!),
                    ],
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),
                    _buildInfoRow('Uploaded by', document.uploadedByName),
                    _buildInfoRow('Type', document.mimeType),
                    _buildInfoRow(
                      'Created',
                      _formatDate(document.createdAt),
                    ),
                    _buildInfoRow(
                      'Modified',
                      _formatDate(document.updatedAt),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Download button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.read<FilesBloc>().add(DownloadDocument(
                        documentId: document.id,
                        documentName: document.name,
                      ));
                },
                icon: const Icon(Icons.download),
                label: const Text('Download'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  IconData _getDocumentIcon(String mimeType) {
    if (mimeType.startsWith('image/')) return Icons.image;
    if (mimeType == 'application/pdf') return Icons.picture_as_pdf;
    if (mimeType.contains('spreadsheet') || mimeType.contains('excel')) {
      return Icons.table_chart;
    }
    if (mimeType.contains('presentation') || mimeType.contains('powerpoint')) {
      return Icons.slideshow;
    }
    if (mimeType.contains('document') || mimeType.contains('word')) {
      return Icons.description;
    }
    return Icons.insert_drive_file;
  }
}
